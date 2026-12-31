# Use the same global lock format as the skills CLI. Stow links the lock, not
# the installed third-party files; personal skill folders are stowed as usual.
__require_skills_home() {
    if [[ ! -f "${HOME}/.agents/.skill-lock.json" ||
          ! "${HOME}/.agents/.skill-lock.json" -ef "${HOME_DIR}/.agents/.skill-lock.json" ||
          -L "${HOME}/.agents" || -L "${HOME}/.agents/skills" || ! -d "${HOME}/.agents/skills" ]]; then
        __print_error "Skills need a stowed lock file and real ~/.agents/skills directory; run '${SCRIPT_NAME} stow' first"
        return 1
    fi
    if ! __command_exists node || ! __command_exists npx; then
        __print_error "npx is required (install Node.js 22.20 or later)"
        return 1
    fi
}

__run_skills() (
    # Force the CLI to use the stowed global lock even if XDG_STATE_HOME is set.
    unset XDG_STATE_HOME
    DISABLE_TELEMETRY=1 npx --yes skills@1.9.0 "$@"
)

# Restore missing shared skills even when another agent has its own copy.
__restore_missing_skills() {
    local missing_skills skill_name skill_source
    missing_skills="$(node -e '
        const { existsSync } = require("node:fs");
        const lock = require(process.argv[1]);
        for (const [name, entry] of Object.entries(lock.skills)) {
            if (existsSync(`${process.env.HOME}/.agents/skills/${name}/SKILL.md`)) continue;
            let source = entry.sourceUrl || entry.source;
            if (entry.sourceType === "github" && entry.skillPath) {
                const folder = entry.skillPath.replace(/\/?SKILL\.md$/, "");
                source = folder ? `${entry.source}/${folder}` : entry.source;
            }
            if (!source) throw new Error(`Cannot restore skill without a source: ${name}`);
            if (entry.ref) source += `#${entry.ref}`;
            console.log([name, source].join("\t"));
        }
    ' "${HOME_DIR}/.agents/.skill-lock.json")" || return 1
    [[ -n "$missing_skills" ]] || return 0

    while IFS=$'\t' read -r skill_name skill_source; do
        __print_info "Restoring missing skill: ${skill_name}"
        __run_skills add "$skill_source" --skill "$skill_name" --global --agent pi --yes || return 1
    done <<< "$missing_skills"
}
