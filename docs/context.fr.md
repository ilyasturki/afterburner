# Contexte et sessions

[English](context.md)

## Ce que l'agent sait

| Chargé | Fichier | Ce qu'il contient |
| --- | --- | --- |
| dans chaque session | `CLAUDE.md` | ce qui vaut dans tous les dépôts, en une dizaine de lignes |
| dans chaque session | `rules/` | un sujet par fichier : quand demander, ce qui est fini |
| dans ce dépôt | `AGENTS.md` | ce qui est vrai d'un dépôt |
| quand la tâche la concerne | `context/*.md` | une fiche par sujet, listée dans un index d'une ligne |
| à l'appel | `skills/` | des procédures |

Les deux premières lignes sont dans chaque session, donc elles restent minuscules. Tout le reste attend dans un fichier qu'une tâche en ait besoin.

- **`CLAUDE.md`** ne contient que ce qui est vrai dans tous les dépôts. Le mien fait [moins de dix lignes](../setup/CLAUDE.md).
- **[`rules/`](../setup/rules)** a un fichier par sujet, quelques lignes chacun : comment m'écrire, quand demander, ce qui compte comme fini.
- **`AGENTS.md`**, un par dépôt, dit ce qui est vrai de ce dépôt : ses machines, ses commandes, ses conventions.
- **Les fiches de contexte** sont un fichier par sujet de mon travail ou de ma vie, listées dans un index avec une ligne chacune. L'agent voit l'index et n'ouvre une fiche que si la tâche la concerne :

  ```
  - [entreprise](context/entreprise.md) : identité légale, facturation, où sont les documents de l'entreprise
  - [mail](context/mail.md) : comptes et calendriers, les pièges de chaque outil
  - [contacts](context/contacts.md) : qui est qui, le ton pour chaque cercle
  ```

- **Les skills** sont des procédures, chargées à l'appel.

Trois règles l'empêchent de pourrir :

1. **Une fiche ne porte que ce qui reste vrai quand l'état change** : identités, emplacements, conventions, pièges d'un outil. Un statut, une version ou un chiffre du moment vivent chez leur propriétaire (la note du projet, la doc du dépôt, la config) et la fiche n'en garde que le lien.
2. **Rien n'est retenu dans mon dos.** La mémoire automatique est coupée (`autoMemoryEnabled: false`). Un fait durable appris en session va dans la fiche qui le couvre, et l'agent propose l'ajout au lieu de le garder pour lui.
3. **Aucune date dans les fichiers.** Ni « mis à jour le », ni « nouveau » : un fichier s'édite comme s'il avait toujours dit ça.

## Sessions

- **La barre de statut** montre le remplissage du contexte, si le cache du prompt est encore chaud et la part consommée des fenêtres d'usage : [`setup/statusline`](../setup/statusline).
- **Un worktree par tâche** quand plusieurs choses avancent en même temps : `claude --worktree`, qui part du commit courant (`worktree.baseRef: "head"`), puis `/land` ramène la branche sur la base.
- **Beaucoup de tâches à la fois** passent par `/dispatch` : un entretien, une session par tâche, une file d'intégration.
- **Loin du clavier**, `/afk` mène la tâche au bout et note chaque décision prise.
- **Les sessions ne sont jamais supprimées** (`cleanupPeriodDays: 36500`). [`/retro`](../setup/skills/retro) les relit et transforme ce qui a raté plusieurs fois en changements de la config.
- **Reprendre et bifurquer** : `claude --resume`, et `claude --fork-session --resume` pour repartir d'une ancienne session sans y toucher.

Les abréviations de shell avec lesquelles je lance tout :

| Abréviation | Lance |
| --- | --- |
| `cc` | `claude` |
| `ccc` | `claude --continue` |
| `ccr` | `claude --resume` |
| `ccrf` | `claude --fork-session --resume` |
| `ccw` | `claude --worktree` |
| `cch`, `ccx`, `ccm` | `claude --effort high`, `xhigh`, `max` |
| `ccs`, `ccf` | `claude --model sonnet`, `fable` |
