USER root

# Vendored agent skills from ai-openshell/openshell. OpenCode discovers global
# skills under ~/.agents/skills, which is /sandbox/.agents/skills at runtime.
COPY --chown=1000:1000 .agents/skills /sandbox/.agents/skills
COPY skills-lock.json /usr/local/share/openshell/skills-lock.json

# Fail the build if the lock schema changes or a vendored skill loses its
# SKILL.md manifest.
RUN set -eux; \
    lock=/usr/local/share/openshell/skills-lock.json; \
    jq -e '.version == 2' "$lock" >/dev/null; \
    test -n "$(find /sandbox/.agents/skills -mindepth 1 -maxdepth 1 -type d)"; \
    for dir in /sandbox/.agents/skills/*/; do \
      [ -f "${dir}SKILL.md" ] || { echo "error: ${dir} is missing SKILL.md" >&2; exit 1; }; \
    done

USER 1000:1000
