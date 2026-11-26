# Audit OWASP Top 10

Faites passer n'importe quelle application web au test **OWASP Top 10 (2021)** depuis VS Code, en un clic.

Le projet contient deux éléments qui fonctionnent ensemble :

| Élément | Rôle | Dossier |
|---|---|---|
| **Plugin Claude Code** `owasp-top10` | La méthode d'audit : ce que Claude vérifie, comment il teste, le format du rapport | [`plugin/`](plugin/) |
| **Extension VS Code** « Audit OWASP Top 10 » | Le bouton 🛡 OWASP, le clic droit et les commandes qui lancent l'audit | [`vscode-extension/`](vscode-extension/) |

Fonctionne quel que soit le langage : Java/Spring, Node.js, PHP, Python, .NET…

---

## Sommaire

1. [Ce que fait l'audit](#ce-que-fait-laudit)
2. [Prérequis](#prérequis)
3. [Installation](#installation)
4. [Utilisation](#utilisation)
5. [Le rapport produit](#le-rapport-produit)
6. [Règles de sécurité de l'audit](#règles-de-sécurité-de-laudit)
7. [Réglages](#réglages)
8. [Dépannage](#dépannage)
9. [Structure du dépôt](#structure-du-dépôt)
10. [Modifier et reconstruire](#modifier-et-reconstruire)

---

## Ce que fait l'audit

Claude Code déroule cinq étapes dans le dossier de l'application :

1. **Cartographie** : langage, framework, routes, rôles, authentification, données sensibles, opérations qui écrivent.
2. **Relecture du code**, catégorie par catégorie, avec preuve (fichier et ligne) pour chaque constat :

   | Catégorie | Exemples de points vérifiés |
   |---|---|
   | A01 Contrôle d'accès | rôle exigé sur chaque route, IDOR, pages d'admin ouvertes, CORS |
   | A02 Cryptographie | hachage des mots de passe, HTTPS, cookies `Secure`/`HttpOnly`, secrets versionnés |
   | A03 Injection | SQL concaténé, XSS (`innerHTML`, `v-html`…), commandes système |
   | A04 Conception | montants fournis par le client, double soumission, limites de volume |
   | A05 Configuration | en-têtes de sécurité, pages d'erreur, endpoints de debug et de supervision |
   | A06 Composants | dépendances vulnérables (`npm audit`, `pip-audit`, OWASP Dependency-Check…) |
   | A07 Authentification | verrouillage, énumération des comptes par le temps de réponse, sessions |
   | A08 Intégrité | scripts externes sans SRI, désérialisation |
   | A09 Journalisation | connexions, actions d'admin, opérations financières, injection dans les journaux |
   | A10 SSRF | appels serveur vers une URL fournie par l'utilisateur |

3. **Tests en boîte noire** non destructifs sur une instance locale ou de test (script [`plugin/scripts/boite-noire.sh`](plugin/scripts/boite-noire.sh)).
4. **Rapport** daté dans le projet audité.
5. **Corrections**, si vous les demandez : par ordre de gravité, avec un test automatisé par faille, puis nouveaux tests en boîte noire pour la colonne « Après ».

## Prérequis

- [Visual Studio Code](https://code.visualstudio.com/) 1.85 ou plus récent.
- [Claude Code](https://docs.claude.com/en/docs/claude-code/overview) installé et connecté (abonnement Claude ou clé API).
- Git (pour installer le plugin depuis GitHub).
- Pour les tests en boîte noire : `bash` et `curl` (fournis avec Git pour Windows).

## Installation

### 1. Le plugin Claude Code

Dans un terminal :

```bash
claude plugin marketplace add spring-sa0/owasp-top10-audit
claude plugin install owasp-top10@owasp-top10-audit --scope user
```

Ou, depuis une session Claude Code :

```
/plugin install owasp-top10 --marketplace spring-sa0/owasp-top10-audit
```

Répondez `y` pour ajouter la marketplace, puis choisissez la portée **utilisateur** (le plugin est alors disponible dans tous vos projets).

### 2. L'extension VS Code

1. Téléchargez [`dist/owasp-top10-audit-1.0.2.vsix`](dist/owasp-top10-audit-1.0.2.vsix) (bouton *Download raw file*).
2. Dans VS Code : Ctrl+Maj+P → **Extensions: Install from VSIX…** → choisissez le fichier.

   Ou en ligne de commande : `code --install-extension owasp-top10-audit-1.0.2.vsix`
3. Rechargez VS Code (Ctrl+Maj+P → **Developer: Reload Window**).

Le bouton **🛡 OWASP** apparaît dans la barre d'état, en bas à gauche.

## Utilisation

Ouvrez le dossier de l'application à auditer, puis au choix :

| Action | Effet |
|---|---|
| Clic sur **🛡 OWASP** (barre d'état) | Audit du projet ouvert (relecture du code) |
| Clic droit sur un dossier → **Auditer ce projet (OWASP Top 10)** | Audit de ce dossier |
| Clic droit sur un dossier → **Auditer ce projet avec tests sur une URL…** | Audit + tests en boîte noire sur l'URL saisie |
| Ctrl+Maj+P → **OWASP: Ouvrir le dernier rapport d'audit** | Aperçu du dernier rapport |

Un terminal **Audit OWASP — <projet>** s'ouvre avec Claude Code. Suivez l'audit, répondez à ses questions (par exemple pour autoriser le lancement de l'application ou les corrections).

Sans VS Code, dans un terminal ouvert sur le projet :

```bash
claude "/owasp-top10:audit"
claude "/owasp-top10:audit http://localhost:8080"
```

On peut aussi simplement écrire à Claude : « fais passer l'audit OWASP à cette application ».

### Lancer l'application pour les tests en boîte noire

Les tests visent une instance **locale ou de test**. Lancez l'application (ou laissez Claude la lancer), puis donnez son URL. Si la configuration locale pointe sur une base de production, l'application doit être lancée sans écriture (écritures, migrations, scripts d'initialisation, tâches planifiées et envois de mails désactivés) ; à défaut, l'audit se limite à la relecture du code.

Le script peut aussi être lancé seul :

```bash
bash plugin/scripts/boite-noire.sh http://localhost:8080 /admin /api/users
# formulaire de connexion différent :
LOGIN_PATH=/auth/login LOGIN_USER_FIELD=email LOGIN_PASS_FIELD=pwd bash plugin/scripts/boite-noire.sh http://localhost:3000
```

Il teste : chemins protégés sans session, endpoints de supervision et de debug, en-têtes de sécurité et cookies, méthode TRACE, pages d'erreur, requêtes depuis une autre origine (CSRF/CORS), verrouillage après 6 échecs, temps de réponse identifiant inconnu / connu, scripts externes sans SRI.

## Le rapport produit

Fichier `docs/securite/audit-owasp-<AAAA-MM>.md` dans le projet audité :

1. **En-tête** : application, branche/commit, date, méthode.
2. **Synthèse** : tableau *Catégorie | Constat | Gravité | État* (Corrigé, À faire, Accepté, Conforme).
3. **Corrections apportées**, regroupées par thème.
4. **Tests en boîte noire** : tableau *Test | Avant | Après*.
5. **Reste à faire (hors code)** : HTTPS, comptes de base de données, conteneur, journaux…

Si un rapport précédent existe, l'audit repart de lui et indique ce qui a changé.

## Règles de sécurité de l'audit

L'audit est conçu pour être sans risque :

- jamais de test contre une production ;
- aucun test destructif, aucun déni de service, pas de force brute au-delà de 6 essais ;
- aucune donnée réelle créée, modifiée ou supprimée ; bases en lecture seule ;
- un secret trouvé est signalé par fichier et par type, jamais affiché ;
- aucun commit ni push sans votre demande.

## Réglages

Dans VS Code : Fichier → Préférences → Paramètres → « Audit OWASP Top 10 ».

| Réglage | Défaut | Rôle |
|---|---|---|
| `owaspTop10.commandeClaude` | *(vide)* | Chemin de `claude.exe`. Vide : recherche automatique dans `~/.local/bin`, puis dans l'extension Claude Code de VS Code. |
| `owaspTop10.urlParDefaut` | `http://localhost:8080` | URL proposée pour les tests en boîte noire. |

## Dépannage

| Problème | Solution |
|---|---|
| « Claude Code introuvable » | Installez Claude Code, ou indiquez le chemin complet de `claude.exe` dans `owaspTop10.commandeClaude`. |
| `claude` n'est pas reconnu dans PowerShell | Ajoutez le dossier au PATH : `[Environment]::SetEnvironmentVariable('Path', [Environment]::GetEnvironmentVariable('Path','User') + ';' + $HOME + '\.local\bin', 'User')`, puis rouvrez VS Code. L'extension, elle, n'a pas besoin du PATH. |
| `Unknown skill: owasp-top10:audit` | Le plugin n'est pas installé : voir [Installation](#1-le-plugin-claude-code). Vérifiez avec `claude plugin list`. |
| Le bouton 🛡 OWASP n'apparaît pas | Rechargez VS Code ; vérifiez que l'extension est activée dans la vue Extensions. |
| Les tests en boîte noire échouent tous | L'application n'est pas lancée, ou l'URL est fausse : ouvrez-la dans un navigateur. |

## Structure du dépôt

```
owasp-top10-audit/
├── .claude-plugin/marketplace.json   ← fait du dépôt une marketplace Claude Code
├── plugin/                           ← plugin Claude Code « owasp-top10 »
│   ├── .claude-plugin/plugin.json
│   ├── skills/audit/SKILL.md         ← la méthode d'audit (/owasp-top10:audit)
│   └── scripts/boite-noire.sh        ← tests en boîte noire
├── vscode-extension/                 ← extension VS Code (sources)
│   ├── package.json                  ← commandes, menus, réglages
│   └── extension.js
└── dist/owasp-top10-audit-1.0.2.vsix ← extension prête à installer
```

## Modifier et reconstruire

- **La méthode d'audit** : éditez `plugin/skills/audit/SKILL.md`, poussez, puis chez chaque utilisateur `claude plugin marketplace update owasp-top10-audit`.
- **L'extension** : modifiez `vscode-extension/`, augmentez `version` dans `package.json`, puis :

  ```bash
  cd vscode-extension
  npx @vscode/vsce package --no-dependencies --out ../dist/
  ```

## Licence

[MIT](LICENSE)
