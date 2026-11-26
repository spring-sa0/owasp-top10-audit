---
name: audit
description: Faire passer à une application web le test OWASP Top 10 (2021) — relecture du code catégorie par catégorie, dépendances vulnérables, tests en boîte noire sur une instance locale, rapport daté avec tableau avant/après, puis corrections et tests. À utiliser dès que l'utilisateur parle d'OWASP, d'audit ou de test de sécurité d'une application web, quel que soit le langage (Java/Spring, Node, PHP, Python, .NET…).
argument-hint: "[URL de l'instance à tester, ex. http://localhost:8080]"
---

# Audit OWASP Top 10 d'une application web

Objectif : un rapport exploitable par l'équipe et des failles corrigées, pas une liste générique. Chaque constat cite un fichier et une ligne, ou une requête et sa réponse.

## Règles de sécurité de l'audit (à respecter avant tout)

- **Jamais contre la production.** Les tests en boîte noire visent une instance locale ou de test. Si la configuration locale (`.env`, `application.properties`, `appsettings.json`…) pointe sur une base de production, lancer l'instance **sans écriture** (désactiver écritures, migrations, scripts SQL d'initialisation, tâches planifiées, envoi de mails) ; si ce n'est pas possible, s'en tenir à la relecture du code et le dire.
- Aucun test destructif, aucun déni de service, pas de force brute au-delà de ce qui prouve un verrouillage (6 essais).
- Ne créer, modifier ni supprimer aucune donnée réelle. Lecture seule sur les bases.
- Ne jamais afficher un secret trouvé : citer le fichier et le type de secret.
- Ne pas commiter ni pousser sans que l'utilisateur le demande.

## 1. Cartographier l'application

- Langage, framework, versions (pom.xml, package.json, composer.json, requirements.txt, *.csproj…).
- Authentification (session, JWT, OAuth), stockage des mots de passe, rôles.
- Liste des routes / endpoints et de qui peut y accéder (contrôleurs, routeurs, filtres, middlewares).
- Données sensibles (paiements, données personnelles) et opérations qui écrivent.
- Un rapport d'audit précédent existe-t-il (`docs/securite/`) ? Si oui, repartir de lui.

## 2. Relecture du code, catégorie par catégorie

Pour chaque catégorie, chercher dans le code (Grep) et noter : constat, preuve (fichier:ligne), gravité (Critique / Haute / Moyenne / Faible), correction.

| Catégorie | À vérifier |
|---|---|
| **A01 Contrôle d'accès** | Chaque route exige-t-elle une session ET le bon rôle (pas seulement « connecté ») ? Contrôle centralisé (filtre/middleware) + contrôle dans le contrôleur. IDOR : un identifiant dans l'URL donne-t-il accès aux données d'un autre ? Pages d'admin servies sans connexion ? Rôle retiré pris en compte avant la fin de session ? CORS trop large ? |
| **A02 Cryptographie** | Mots de passe : BCrypt/Argon2/PBKDF2, jamais en clair ni MD5/SHA1. HTTPS, cookie `Secure`/`HttpOnly`/`SameSite`. Secrets dans le code ou versionnés (`git log -p` sur les fichiers de config). |
| **A03 Injection** | SQL concaténé avec une saisie (`+`, `format`, f-string, `${}` dans une requête) ; requêtes paramétrées partout. XSS : `innerHTML`, `v-html`, `dangerouslySetInnerHTML`, `|safe`, `{!! !!}`, `Html.Raw` avec des données ; encodage des paramètres d'URL. Commandes système avec une saisie. |
| **A04 Conception** | Montants ou prix fournis par le client et non recalculés ; double soumission ; limites de volume ; validation des rôles et des saisies (listes fermées) ; opérations financières sans contrôle du caissier/compte. |
| **A05 Configuration** | En-têtes : CSP, X-Frame-Options/frame-ancestors, X-Content-Type-Options, Referrer-Policy, HSTS. Pages d'erreur sans trace technique. Endpoints de debug/supervision (Actuator, /debug, phpinfo, Swagger en prod). Conteneur en root, comptes de base avec trop de droits. |
| **A06 Composants** | Versions des dépendances et CVE connues : `mvn org.owasp:dependency-check-maven:check` ou `mvn versions:display-dependency-updates`, `npm audit`, `pip-audit`, `composer audit`, `dotnet list package --vulnerable`. Bibliothèques CDN en version « latest ». |
| **A07 Authentification** | Verrouillage après échecs ; message d'erreur identique quel que soit le motif ; temps de réponse identique pour un identifiant inconnu (sinon énumération) ; régénération de la session à la connexion ; expiration ; politique de mot de passe. |
| **A08 Intégrité** | Scripts externes sans SRI (`integrity=`) ; désérialisation d'objets non fiables ; mises à jour/artefacts non vérifiés. |
| **A09 Journalisation** | Connexions (réussies/échouées), verrouillages, actions d'admin, opérations financières, accès refusés sont-ils journalisés avec l'utilisateur ? Saisies nettoyées avant le journal (pas d'injection de lignes) ; pas de mot de passe dans les logs. |
| **A10 SSRF** | Le serveur appelle-t-il une URL fournie par l'utilisateur (webhook, import par URL, aperçu) ? Liste d'autorisation, blocage des adresses internes. |

## 3. Tests en boîte noire

Construire et lancer l'application localement (selon les règles ci-dessus), en arrière-plan, puis exécuter le script fourni :

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/boite-noire.sh" http://localhost:8080 /admin /api/users
```

Les arguments après l'URL sont les chemins protégés à tester (pris dans la cartographie). Compléter à la main selon l'application : appel d'une API d'écriture avec un compte de rôle insuffisant, IDOR en changeant un identifiant, etc. Garder la sortie « avant » pour le tableau du rapport. Arrêter l'instance à la fin.

Si l'application a une interface, vérifier dans le navigateur qu'aucune violation de CSP n'apparaît dans la console.

## 4. Rapport

Écrire `docs/securite/audit-owasp-<AAAA-MM>.md` (en français sauf demande contraire) :

1. En-tête : application, branche/commit, date, méthode (relecture, boîte noire, outils).
2. **Synthèse** : tableau Catégorie | Constat | Gravité | État (Corrigé / À faire (serveur) / Accepté / Conforme). Les constats critiques en premier dans chaque catégorie.
3. **Corrections apportées**, regroupées par thème.
4. **Résultats des tests en boîte noire** : tableau Test | Avant | Après.
5. **Reste à faire (hors code)** : HTTPS, comptes de base, conteneur, journaux…

## 5. Corriger

Demander à l'utilisateur s'il veut les corrections (sauf s'il l'a déjà demandé). Puis, par ordre de gravité :
- corriger en restant dans le style du projet ;
- ajouter un test automatisé par faille corrigée (ex. `OwaspSecuriteTest`) ;
- lancer toute la suite de tests ;
- relancer les tests en boîte noire et remplir la colonne « Après ».

Terminer par un résumé court : nombre de failles par gravité, ce qui est corrigé, ce qui reste à faire et par qui.
