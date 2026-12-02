# Strands Box + Claude Code inside an AgentCore Runtime container.
# AgentCore requires linux/arm64 and an HTTP server on port 8080.
FROM --platform=linux/arm64 public.ecr.aws/amazonlinux/amazonlinux:2023

# Box on Linux needs: glibc 2.34+ (AL2023 has it), libgcc, python3,
# curl, and GNU utilities.
# No `coreutils` here: AL2023 ships coreutils-single, which provides it
# and conflicts with the full package.
RUN dnf install -y libgcc python3 python3-pip tar gzip gawk sed grep \
        diffutils findutils git shadow-utils util-linux && \
    dnf clean all

# boto3: app.py calls AgentCore Identity (workload token -> vaulted key).
RUN pip3 install --no-cache-dir boto3

# Non-root user: Box writes project files as root when run as root.
RUN useradd -m agent
USER agent
WORKDIR /home/agent

# Native Claude Code (the npm package does not work in a box).
RUN curl -fsSL https://claude.ai/install.sh | bash

# Strands Box.
RUN curl -fsSL https://raw.githubusercontent.com/strands-agents/box/main/install.sh | sh && \
    ~/.local/bin/box telemetry off || true

ENV PATH="/home/agent/.local/bin:${PATH}"

# The Box profile and policy baked into the image.
COPY --chown=agent:agent profile/ /home/agent/.strands/box/profiles/claude/

# The workspace the agent works in (one per session).
RUN mkdir -p /home/agent/workspace

# The HTTP server AgentCore calls.
COPY --chown=agent:agent app.py /home/agent/app.py
# Agent-side MCP config for the Gateway (A6); passed via --mcp-config.
COPY --chown=agent:agent gw-mcp.json /home/agent/workspace/gw-mcp.json

EXPOSE 8080
ENTRYPOINT ["python3", "/home/agent/app.py"]
