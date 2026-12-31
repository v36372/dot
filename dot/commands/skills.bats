#!/usr/bin/env bats
# Check the CLI/stow boundaries without contacting npm or GitHub.
setup() {
    load "../tests/test-helpers"
    load_dot_for_test
    command -v stow >/dev/null || skip "GNU Stow not installed"
    command -v node >/dev/null || skip "Node.js not installed"
    REPO="$DOT_TEST_TMP/repo"
    mkdir -p "$REPO/home/.agents/skills/personal" "$DOT_TEST_TMP/bin"
    cp -R "$DOT_ROOT" "$REPO/dot"
    DOT="$REPO/dot/bin/dot"
    LOCK="$REPO/home/.agents/.skill-lock.json"
    printf '{"version":3,"skills":{"example":{"source":"owner/repo","sourceType":"github","sourceUrl":"https://github.com/owner/repo.git","skillPath":"skills/example/SKILL.md"}}}\n' > "$LOCK"
    printf 'personal skill\n' > "$REPO/home/.agents/skills/personal/SKILL.md"
    export PATH="$DOT_TEST_TMP/bin:$PATH" XDG_STATE_HOME="$DOT_TEST_TMP/xdg"
    cat > "$DOT_TEST_TMP/bin/npx" <<'SH'
#!/bin/bash
set -euo pipefail
[[ -z "${XDG_STATE_HOME:-}" && "$1 $2" == '--yes skills@1.9.0' ]]
echo "$*" >> "$HOME/skills-calls"
case "$3" in
    add)
        [[ "${FAIL_ADD:-}" != 1 ]] || exit 42
        [[ "${SKIP_INSTALL:-}" != 1 ]] || exit 0
        skill=added
        while [[ $# -gt 0 ]]; do
            if [[ "$1" == --skill ]]; then skill="$2"; break; fi
            shift
        done
        mkdir -p "$HOME/.agents/skills/$skill"; touch "$HOME/.agents/skills/$skill/SKILL.md"
        ;;
    update)
        [[ "${SKIP_INSTALL:-}" != 1 ]] || exit 0
        # The upstream CLI counts another agent's copy as installed.
        [[ ! -f "$HOME/.claude/skills/example/SKILL.md" ]] || exit 0
        mkdir -p "$HOME/.agents/skills/example"; touch "$HOME/.agents/skills/example/SKILL.md"
        ;;
    remove)
        rm "$HOME/.agents/skills/$4/SKILL.md"
        node -e 'const fs = require("node:fs"), [path, name] = process.argv.slice(1), lock = require(path); delete lock.skills[name]; fs.writeFileSync(path, JSON.stringify(lock));' "$HOME/.agents/.skill-lock.json" "$4"
        ;;
    *) exit 1 ;;
esac
SH
    chmod +x "$DOT_TEST_TMP/bin/npx"
}

teardown() {
    cleanup_dot_test
}

@test "stow keeps the skills directory real; sync restores and remove only touches locked skills" {
    run "$DOT" skills-sync
    [ "$status" -ne 0 ]
    [ ! -e "$HOME/skills-calls" ]

    run "$DOT" stow
    [ "$status" -eq 0 ]
    [ ! -L "$HOME/.agents/skills" ]
    [ -L "$HOME/.agents/skills/personal" ]
    [ "$HOME/.agents/.skill-lock.json" -ef "$LOCK" ]

    SKIP_INSTALL=1 run "$DOT" skills-sync
    [ "$status" -ne 0 ]
    [[ "$output" == *"Skill not installed: example"* ]]
    run "$DOT" skills-sync
    [ "$status" -eq 0 ]
    [ -f "$HOME/.agents/skills/example/SKILL.md" ]
    [ ! -e "$REPO/home/.agents/skills/example" ]

    run "$DOT" add-skill https://github.com/owner/repo/tree/main/skills/added
    [ "$status" -eq 0 ]
    [ -f "$HOME/.agents/skills/added/SKILL.md" ]
    grep -q 'add https://github.com/owner/repo/tree/main/skills/added --global --agent pi --yes$' "$HOME/skills-calls"

    run "$DOT" remove-skill personal
    [ "$status" -ne 0 ]
    [ -f "$HOME/.agents/skills/personal/SKILL.md" ]
    run "$DOT" remove-skill example
    [ "$status" -eq 0 ]
    [ ! -f "$HOME/.agents/skills/example/SKILL.md" ]
    ! grep -q example "$LOCK"
}

@test "a lock-only repo can restore third-party skills on a fresh home" {
    rm -r "$REPO/home/.agents/skills"
    run "$DOT" stow
    [ "$status" -eq 0 ]
    [ -d "$HOME/.agents/skills" ] && [ ! -L "$HOME/.agents/skills" ]
    run "$DOT" skills-sync
    [ "$status" -eq 0 ]
    [ -f "$HOME/.agents/skills/example/SKILL.md" ]
    [ ! -e "$REPO/home/.agents/skills" ]
}

@test "sync restores the shared skill when only another agent has a copy" {
    run "$DOT" stow
    [ "$status" -eq 0 ]
    mkdir -p "$HOME/.claude/skills/example"
    printf 'keep Claude copy\n' > "$HOME/.claude/skills/example/SKILL.md"

    run "$DOT" skills-sync
    [ "$status" -eq 0 ]
    [ -f "$HOME/.agents/skills/example/SKILL.md" ]
    [ "$(cat "$HOME/.claude/skills/example/SKILL.md")" = 'keep Claude copy' ]
    grep -q 'add owner/repo/skills/example --skill example --global --agent pi --yes$' "$HOME/skills-calls"
    [ ! -e "$REPO/home/.agents/skills/example" ]

    run "$DOT" skills-sync
    [ "$status" -eq 0 ]
    [ "$(grep -c 'skills@1.9.0 add ' "$HOME/skills-calls")" -eq 1 ]
}

@test "sync restores a missing SKILL.md using the locked path and ref" {
    run "$DOT" stow
    [ "$status" -eq 0 ]
    mkdir -p "$HOME/.claude/skills/example" "$HOME/.agents/skills/example"
    touch "$HOME/.claude/skills/example/SKILL.md"
    node -e 'const fs = require("node:fs"), path = process.argv[1], lock = require(path); lock.skills.example.ref = "feature/skills"; fs.writeFileSync(path, JSON.stringify(lock));' "$LOCK"

    run "$DOT" skills-sync
    [ "$status" -eq 0 ]
    [ -f "$HOME/.agents/skills/example/SKILL.md" ]
    grep -q 'add owner/repo/skills/example#feature/skills --skill example --global --agent pi --yes$' "$HOME/skills-calls"
}

@test "sync fails if restoring a missing shared skill fails" {
    run "$DOT" stow
    [ "$status" -eq 0 ]
    mkdir -p "$HOME/.claude/skills/example"
    touch "$HOME/.claude/skills/example/SKILL.md"

    FAIL_ADD=1 run "$DOT" skills-sync
    [ "$status" -ne 0 ]
    grep -q 'add owner/repo/skills/example --skill example --global --agent pi --yes$' "$HOME/skills-calls"
    [ ! -f "$HOME/.agents/skills/example/SKILL.md" ]
    [ -f "$HOME/.claude/skills/example/SKILL.md" ]
}
