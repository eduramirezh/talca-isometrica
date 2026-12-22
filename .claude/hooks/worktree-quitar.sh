#!/usr/bin/env bash
# Hook WorktreeRemove (.claude/settings.json): quita el worktree de una sesión, al borrarla en la vista de agentes (Ctrl+X
# dos veces) o con ExitWorktree. Claude Code le pasa por stdin un JSON con «worktree_path» (no «path»: con ese nombre
# el hook falló siempre hasta diciembre de 2026). --force dos veces, porque Claude Code los deja bloqueados: lo que no
# esté en un commit se pierde. Los enlaces de tools/preparar.sh se borran como enlaces, sin tocar lo que apuntan.
#
# La rama worktree-<nombre> se borra solo si ya no lleva nada propio: unida a main (el local o el de origin) o igual a
# la que está en origin; si no, queda, y lo dice. Si el worktree no se pudo quitar sale con 1, y Claude Code muestra
# el error y deja la sesión.
set -euo pipefail
ruta="$(python3 -c "import sys, json; print(json.load(sys.stdin).get('worktree_path') or '')")"
[[ $ruta == */.claude/worktrees/* ]] || { echo "worktree-quitar: «worktree_path» no es un worktree de .claude/worktrees/: «${ruta}»" >&2; exit 1; }
principal="${ruta%%/.claude/worktrees/*}"
rama="worktree-$(basename "$ruta")"
cd "$principal"   # el hook parte dentro del worktree que va a borrar
if [[ -e $ruta ]]; then
	git worktree remove -f -f "$ruta" >&2 || { echo "worktree-quitar: git worktree remove falló: $ruta" >&2; exit 1; }
fi
git worktree prune
if git show-ref -q --verify "refs/heads/$rama"; then
	sha="$(git rev-parse "refs/heads/$rama")"
	if git merge-base --is-ancestor "$sha" main 2>/dev/null \
		|| git merge-base --is-ancestor "$sha" origin/main 2>/dev/null \
		|| [[ $sha == "$(git rev-parse -q --verify "refs/remotes/origin/$rama" 2>/dev/null)" ]]; then
		git branch -D "$rama" >&2
	else
		echo "worktree-quitar: la rama $rama tiene commits que no están en main ni en origin: queda (git branch -D $rama la borra)" >&2
	fi
fi
