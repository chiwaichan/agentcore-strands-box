"""AgentCore Runtime entrypoint that runs Claude Code inside a Strands Box.

AgentCore contract:
  GET  /ping         -> {"status": "Healthy"}
  POST /invocations  -> {"prompt": "..."} in, {"result": "..."} out
  POST /invocations with {"stream": true} -> text/event-stream, one SSE
    event per Claude Code stream-json line (init, tool use, text, result)
"""

import json
import os
import subprocess
import threading
import traceback
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

# A7: async tasks. One microVM per session; tasks live for the session.
TASKS = {}  # id -> {"status": "running"|"done", "result": dict}

WORKSPACE = "/home/agent/workspace"
TIMEOUT_SECONDS = 600
# The runtime's auto-created workload identity and the API-key provider
# made with: aws bedrock-agentcore-control create-api-key-credential-provider
WORKLOAD_NAME = os.environ.get("WORKLOAD_NAME", "agentcore_strands_box-KYK5KlHrTH")
KEY_PROVIDER = os.environ.get("KEY_PROVIDER", "box-demo")


def fetch_identity_key(user_id):  # -> str or None (py3.9 in the image)
    """Fetch the vaulted API key from AgentCore Identity.

    The key lives in Identity's vault — not in this image, not in an env
    var, never shown to the agent (Box hands the agent a stand-in).
    """
    try:
        import boto3  # installed in the image

        client = boto3.client("bedrock-agentcore", region_name="us-west-2")
        token = client.get_workload_access_token_for_user_id(
            workloadName=WORKLOAD_NAME, userId=user_id,
        )["workloadAccessToken"]
        return client.get_resource_api_key(
            resourceCredentialProviderName=KEY_PROVIDER,
            workloadIdentityToken=token,
        )["apiKey"]
    except Exception:  # noqa: BLE001 - run without the key rather than fail
        traceback.print_exc()
        return None


def run_in_box(prompt: str, continue_conv: bool = False, user_id: str = "",
               use_gateway: bool = False) -> dict:
    """Run one Claude Code turn inside a box and return its output."""
    cmd = [
        "box", "run", "claude", "--no-banner",
        "--", "-p", prompt, "--output-format", "json",
    ]
    if continue_conv:
        # Same AgentCore session -> same microVM -> the box's storage
        # still holds the conversation; --continue resumes it.
        cmd.append("--continue")
    if use_gateway:
        cmd += ["--mcp-config", "gw-mcp.json", "--strict-mcp-config"]
    env = dict(os.environ)
    # The credentialed route needs its variable to exist; a placeholder
    # keeps keyless invocations working.
    env.setdefault("DEMO_API_KEY", "not-configured")
    if user_id:
        key = fetch_identity_key(user_id)
        if key:
            # Box's credentialed route swaps the agent's stand-in for
            # this value on requests to the route's host only.
            env["DEMO_API_KEY"] = key
    proc = subprocess.run(
        cmd,
        cwd=WORKSPACE,
        capture_output=True,
        text=True,
        timeout=TIMEOUT_SECONDS,
        env=env,
    )
    if proc.returncode != 0:
        return {"error": proc.stderr[-4000:], "exit_code": proc.returncode}
    # Claude Code -p --output-format json prints one JSON object;
    # box notes go to stderr.
    for line in reversed(proc.stdout.strip().splitlines()):
        line = line.strip()
        if line.startswith("{"):
            return {"result": json.loads(line)}
    return {"result": proc.stdout[-4000:]}


def emit_audit() -> None:
    """Print the latest box run's policy decisions to stdout -> CloudWatch.

    Every line is prefixed BOX-AUDIT so a CloudWatch Logs filter like
    { $.message = "BOX-AUDIT*" } or the console search `BOX-AUDIT deny`
    finds each allow/deny with its rule name.
    """
    try:
        runs = subprocess.run(
            ["box", "runs", "list"], capture_output=True, text=True, timeout=30,
        )
        box_id = next(
            (f for line in runs.stdout.splitlines() for f in line.split()
             if f.startswith("b-")),
            None,
        )
        if not box_id:
            return
        hist = subprocess.run(
            ["box", "runs", "history", box_id],
            capture_output=True, text=True, timeout=30,
        )
        for line in hist.stdout.splitlines():
            print(f"BOX-AUDIT {box_id} {line}", flush=True)
    except Exception:  # noqa: BLE001 - auditing must never fail the request
        traceback.print_exc()


def stream_from_box(prompt: str, wfile) -> None:
    """Stream Claude Code's stream-json lines as server-sent events."""
    cmd = [
        "box", "run", "claude", "--no-banner",
        "--", "-p", prompt, "--output-format", "stream-json",
        "--include-partial-messages", "--verbose",
    ]
    proc = subprocess.Popen(
        cmd,
        cwd=WORKSPACE,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
    )
    try:
        for line in proc.stdout:
            line = line.strip()
            if line.startswith("{"):
                wfile.write(f"data: {line}\n\n".encode())
                wfile.flush()
    finally:
        code = proc.wait(timeout=30)
        wfile.write(f'data: {{"type": "exit", "code": {code}}}\n\n'.encode())
        wfile.flush()


class Handler(BaseHTTPRequestHandler):
    def _send(self, code: int, body: dict) -> None:
        data = json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path == "/ping":
            # HealthyBusy keeps the session alive while async work runs.
            busy = any(t["status"] == "running" for t in TASKS.values())
            self._send(200, {"status": "HealthyBusy" if busy else "Healthy"})
        else:
            self._send(404, {"error": "not found"})

    def do_POST(self):
        if self.path != "/invocations":
            self._send(404, {"error": "not found"})
            return
        length = int(self.headers.get("Content-Length", 0))
        try:
            payload = json.loads(self.rfile.read(length) or b"{}")
            # A7: poll a started task (same session -> same microVM).
            if payload.get("task"):
                task = TASKS.get(payload["task"])
                self._send(200, task or {"error": "unknown task"})
                return
            prompt = payload.get("prompt") or payload.get("input") or ""
            if not prompt:
                self._send(400, {"error": "send {\"prompt\": \"...\"}"})
                return
            # A7: run in the background, answer immediately with a task id.
            if payload.get("async"):
                task_id = str(uuid.uuid4())[:8]
                TASKS[task_id] = {"status": "running", "result": None}

                def work():
                    try:
                        TASKS[task_id]["result"] = run_in_box(
                            prompt, user_id=str(payload.get("user_id") or ""))
                    finally:
                        TASKS[task_id]["status"] = "done"
                        emit_audit()

                threading.Thread(target=work, daemon=True).start()
                self._send(202, {"accepted": True, "task": task_id})
                return
            if payload.get("stream"):
                self.send_response(200)
                self.send_header("Content-Type", "text/event-stream")
                self.send_header("Cache-Control", "no-cache")
                self.end_headers()
                stream_from_box(prompt, self.wfile)
                emit_audit()
                return
            result = run_in_box(
                prompt,
                bool(payload.get("continue")),
                str(payload.get("user_id") or ""),
                bool(payload.get("gateway")),
            )
            emit_audit()
            self._send(200, result)
        except subprocess.TimeoutExpired:
            self._send(504, {"error": "box run timed out"})
        except Exception as exc:  # noqa: BLE001 - report any failure to the caller
            traceback.print_exc()  # goes to stderr -> CloudWatch
            self._send(500, {"error": str(exc)})


if __name__ == "__main__":
    # Threading: health pings keep answering while an invocation runs.
    ThreadingHTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
