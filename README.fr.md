# afterburner

[English](README.md) · Français

Ma façon de travailler avec Claude Code : mes skills, mes règles, mes réglages et les extensions que j'ai écrites, exportés depuis la config que j'utilise tous les jours.

```
claude plugin install afterburner --marketplace ilyasturki/afterburner
```

## Demander avant de construire

![Une session Claude Code où /clarify lit le code, puis pose une question avec sa recommandation en premier](assets/clarify.png)

Je tape une phrase vague. `/clarify` lit d'abord le code, donc aucune question ne porte sur un fait, puis me pose toutes les décisions en une fois, sa recommandation en premier.

## Un commit par sujet

![Une session Claude Code où /commit transforme trois changements mélangés en trois commits](assets/commit.gif)

`/commit` découpe ce qui traîne dans le répertoire de travail en commits qui font chacun une seule chose. Ici, un correctif, une fonctionnalité et un README étaient mélangés : il en sort trois commits.

## Un backlog en parallèle

<img src="assets/dispatch.fr.svg" alt="Un lancement de dispatch : trois tâches notées, une question, trois sessions en parallèle, leurs commits arrivés sur main, puis livré et vérifié" width="560">

`/dispatch` prend une pile de tâches, m'interroge une seule fois, lance une session par tâche dans son propre worktree, intègre les branches par une seule file et livre. Il lui faut [trash-cli](https://github.com/andreafrancia/trash-cli).

## Ce que l'agent sait

| Chargé | Fichier | Ce qu'il contient |
| --- | --- | --- |
| dans chaque session | `CLAUDE.md` | ce qui vaut dans tous les dépôts, en une dizaine de lignes |
| dans chaque session | `rules/` | un sujet par fichier : quand demander, ce qui est fini |
| dans ce dépôt | `AGENTS.md` | ce qui est vrai d'un dépôt |
| quand la tâche la concerne | `context/*.md` | une fiche par sujet, listée dans un index d'une ligne |
| à l'appel | `skills/` | des procédures |

La mémoire automatique est coupée. Un fait à garder va dans le fichier qui couvre son sujet, où je peux le lire et le corriger. [Comment je gère le contexte et les sessions](docs/context.fr.md).

## Tous les skills

Installés par le plugin, ils s'appellent `/afterburner:<nom>`. Les points disent ce qu'un lancement coûte en tokens : ●○○ à peine plus qu'un échange normal, ●●○ il lit beaucoup de code ou lance la suite de tests, ●●● il démarre plusieurs agents ou des sessions entières.

| Skill | Ce qu'il fait, et pourquoi je le garde | Tokens |
| --- | --- | --- |
| `/clarify` | Lit le code, puis me pose toutes les décisions en une fois, sa recommandation en premier. L'agent arrête de construire sur une supposition, et je réponds une fois au lieu de corriger trois fois. | ●●○ |
| `/dispatch` | Lance une pile de tâches en sessions parallèles : un seul entretien, un worktree par tâche, une seule file d'intégration, puis la livraison. Un backlog avance pendant que je fais autre chose. | ●●● |
| `/refactor` | Cartographie un code, classe les changements qui valent le coup, me laisse choisir, puis les intègre un par un en relançant les tests après chacun. Il trouve les couches et les doublons qu'on ne pense pas à demander. | ●●● |
| `/testing` | Des tests qui pilotent le vrai écran, la vraie API et le vrai serveur, chacun vu en échec avant de compter, avec un rapport que je peux ouvrir. Je ne lis pas le code : c'est comme ça que je lui fais confiance. | ●●○ |
| `/interface` | Conçoit et relit une interface : enlever d'abord, des variantes rendues avant le moindre code, vérifié sur le vrai écran. Je choisis sur des images, pas sur des descriptions. | ●●○ |
| `/bump-deps` | Met à jour les dépendances : les sûres en bloc, celles qui cassent un lot à la fois, puis le vrai build vérifié, pas seulement les tests. npm, Go, Cargo et flakes Nix. | ●●○ |
| `/commit` | Découpe le répertoire de travail en commits qui font chacun une seule chose, dans la convention du dépôt. Tous mes commits passent par lui : l'historique reste lisible sans que j'écrive un message. | ●○○ |
| `/land` | Rebase la branche d'un worktree sur la branche de base, puis avance la base dessus. Il termine chaque session `claude --worktree` sans commit de fusion. | ●○○ |
| `/release` | Changelog, numéro de version, tag, push, puis la release publiée vérifiée. Un mot à la place d'une liste d'étapes. | ●●○ |
| `/understand` | Explique un concept, une application ou un système jusqu'à ce que je puisse le réexpliquer, et note ce qui passe avec moi et ce qui ne passe pas. Il se charge tout seul dès que je demande comment quelque chose marche. | ●●○ |
| `/writing` | Mails, textes de site, documents et pull requests avec ta voix. La voix vient de textes que tu as écrits seul, jamais d'un texte qu'une IA a aidé à écrire, et chaque brouillon passe par une relecture qui enlève les tics d'IA. Tu apportes tes propres textes : les miens ne sont pas dans ce dépôt. | ●●○ |
| `/writing-blog` | Un article de blog construit en t'interrogeant d'abord, pour que chaque phrase remonte à quelque chose que tu as dit, puis son jumeau dans une seconde langue. | ●●○ |
| `/writing-for-socials` | La voix décontractée, à partir du même genre de textes : messages, posts X, commentaires Reddit. Il lit tout le fil et vérifie ce qu'il affirme avant de répondre. | ●○○ |
| `/writing-for-agents` | Écrit et corrige les skills, `AGENTS.md` et `CLAUDE.md` : le but d'abord, une direction plutôt qu'une procédure, bien moins que ce qui paraît complet. C'est pour ça que les skills ici sont courts. | ●○○ |

Petits outils :

| Skill | Ce qu'il fait | Tokens |
| --- | --- | --- |
| `/afk` | Dit à la session que je suis absent : elle mène la tâche au bout, prend sa propre recommandation à chaque décision, la note et finit sur un récapitulatif. | ●○○ |
| `/next` | Où on en est en une ligne, le seul prochain pas en une autre. Il conseille et ne change rien. | ●○○ |
| `/spell` | Corrige l'orthographe et la grammaire d'un texte tapé ou dicté sans le reformuler. Français ou anglais. | ●○○ |
| `/imagegen` | Confie un brief au CLI [codex](https://github.com/openai/codex) quand le livrable est une image. L'image est générée du côté d'OpenAI. | ●○○ |

## Extensions

Chacune s'installe à part : `claude plugin install <nom> --marketplace ilyasturki/afterburner`.

| Extension | Ce qu'elle fait |
| --- | --- |
| [`souffleur`](plugins/souffleur) | un prompteur pour les appels : il écoute les deux côtés et donne la transcription à Claude quand je demande quoi dire |
| [`whatsapp`](plugins/whatsapp) | lire et envoyer des messages WhatsApp ; le pont vers WhatsApp ne démarre que quand une session en a besoin. Il enveloppe [whatsapp-mcp](https://github.com/verygoodplugins/whatsapp-mcp), à compiler soi-même |
| [`copy-session-id`](plugins/copy-session-id) | ajoute `/copy-session-id`, qui copie l'identifiant de la session dans le presse-papiers |

## Reprendre ma config

[`setup/`](setup) est ce que contient mon `~/.claude`. Rien ne s'y installe tout seul : tu copies ce que tu veux. Les hooks et la barre de statut ont besoin de `jq`.

1. Installe les skills avec la commande en haut de cette page.
2. Copie les fichiers. Ils remplacent ceux du même nom :

   ```
   git clone https://github.com/ilyasturki/afterburner && cd afterburner/setup
   cp CLAUDE.md statusline ~/.claude/
   cp -r rules hooks ~/.claude/
   ```

3. Ouvre [`settings.json`](setup/settings.json) à côté du tien et prends-y des lignes au lieu de remplacer ton fichier : il porte mon modèle, mes permissions et le mode auto. Les lignes dont les fichiers copiés ont besoin sont `statusLine` et `hooks`.

Ce que tu obtiens :

| Fichier | Ce qu'il fait |
| --- | --- |
| [`CLAUDE.md`](setup/CLAUDE.md) | les deux règles que je veux dans tous les dépôts |
| [`rules/`](setup/rules) | comment m'écrire, quand demander, ce qui est fini, comment committer |
| [`statusline`](setup/statusline) | contexte utilisé, cache du prompt encore chaud ou non, quotas consommés |
| [`hooks/`](setup/hooks) | l'un refuse un `git commit` qui n'est pas passé par `/commit` ; l'autre refuse un `pkill -f` qui tuerait son propre shell |
| [`keybindings.json`](setup/keybindings.json) | mes raccourcis, à piocher : deux d'entre eux appellent les extensions |
| [`settings.json`](setup/settings.json) | mémoire automatique coupée, sessions jamais supprimées, worktrees partant du commit courant : [pourquoi](docs/context.fr.md) |

Trois skills qui n'ont de sens que sur mes machines sont là pour être lus : [`maxing`](setup/skills/maxing), [`retro`](setup/skills/retro), [`scheduler`](setup/skills/scheduler).

## Crédits

J'utilise aussi [`grilling`](https://github.com/mattpocock/skills) de Matt Pocock, [`humanizer`](https://github.com/blader/humanizer) de blader et [`humaniseur-fr`](https://github.com/samber/cc-skills) de samber, tels quels : installe-les depuis leurs auteurs. `writing-for-agents` porte le même nom qu'un skill de Matt Pocock ; le texte est le mien.

MIT
