#!/usr/bin/env bash
# Tests OWASP Top 10 en boîte noire, sans compte, non destructifs.
# Usage : boite-noire.sh <url_de_base> [chemin_protégé ...]
# Exemple : boite-noire.sh http://localhost:8080 /admin /api/users
B=${1:?"URL de base attendue, ex. http://localhost:8080"}
B=${B%/}
shift
PROTEGES=("$@")
[ ${#PROTEGES[@]} -eq 0 ] && PROTEGES=(/admin /admin.html /api /api/users /dashboard)

code() { curl -s -o /dev/null -m 15 -w '%{http_code} %{redirect_url}' "$@"; }
entetes() { curl -s -m 15 -D - -o /dev/null "$B$1"; }

echo "Cible : $B"
echo
echo "== A01 Chemins protégés sans session (attendu : 401/403 ou redirection vers la connexion) =="
for p in "${PROTEGES[@]}"; do printf '  %-45s %s\n' "GET $p" "$(code "$B$p")"; done

echo
echo "== A05 Supervision et debug exposés (attendu : 401/403/404) =="
for p in /actuator /actuator/env /actuator/heapdump /actuator/mappings /env /debug /phpinfo.php \
         /swagger-ui.html /swagger-ui/index.html /v3/api-docs /.env /.git/config /server-status /console /h2-console; do
  printf '  %-45s %s\n' "GET $p" "$(code "$B$p")"
done

echo
echo "== A05 En-têtes de sécurité sur / =="
H=$(entetes /)
for h in Content-Security-Policy X-Frame-Options X-Content-Type-Options Referrer-Policy Permissions-Policy Strict-Transport-Security; do
  echo "$H" | grep -qi "^$h:" && echo "  présent : $h" || echo "  ABSENT  : $h"
done
echo "$H" | grep -i -E '^(server|x-powered-by|x-aspnet-version):' | sed 's/^/  divulgation : /'
echo "  Cookies :"; echo "$H" | grep -i '^set-cookie' | sed 's/^/    /' || true
echo "$H" | grep -i '^set-cookie' | grep -qvi 'httponly' && echo "  ATTENTION : cookie sans HttpOnly"

echo
echo "== A05 Méthodes HTTP et pages d'erreur =="
printf '  %-45s %s\n' "TRACE /" "$(code -X TRACE "$B/")"
echo "  404 :"; curl -s -m 15 "$B/nexiste-pas-$RANDOM" | head -c 300 | tr '\n' ' '; echo
echo "  Paramètre invalide :"; curl -s -m 15 "$B/api/x?id=%27%22%3C" | head -c 300 | tr '\n' ' '; echo
echo "  (rechercher : stack trace, Exception, ORA-, SQLSTATE, chemins de fichiers, versions)"

echo
echo "== A01/CSRF Requête depuis une autre origine =="
for p in /login /api/login; do
  printf '  %-45s %s\n' "POST $p Origin=evil" "$(code -X POST -H 'Origin: https://evil.example' -d 'username=a&password=b' "$B$p")"
done
echo "  CORS :"; curl -s -m 15 -D - -o /dev/null -H 'Origin: https://evil.example' "$B/api" | grep -i '^access-control-allow' | sed 's/^/    /' || echo "    aucun en-tête CORS"

echo
echo "== A07 Connexion (à adapter : chemin et champs du formulaire) =="
LOGIN=${LOGIN_PATH:-/login}
U=${LOGIN_USER_FIELD:-username}; P=${LOGIN_PASS_FIELD:-password}
for i in 1 2 3 4 5 6; do
  r=$(curl -s -m 15 -o /dev/null -w '%{http_code} %{redirect_url}' -X POST -d "$U=audit_inexistant_$$&$P=Mauvais$i" "$B$LOGIN")
  echo "  essai $i -> $r"
done
echo "  Temps de réponse : identifiant inconnu vs identifiant courant (écart net = énumération possible)"
for u in "zz_inconnu_$RANDOM" admin; do
  t=$(curl -s -m 15 -o /dev/null -w '%{time_total}' -X POST -d "$U=$u&$P=xxxxxxxxxx1" "$B$LOGIN")
  echo "    $u : ${t}s"
done

echo
echo "== A08 Scripts externes sans SRI sur / =="
curl -s -m 15 "$B/" | grep -o -i -E '<(script|link)[^>]+(src|href)="https?://[^"]+"[^>]*>' | grep -v -i 'integrity=' | sed 's/^/  sans SRI : /' || true

echo
echo "Fin. Comparer avec la relecture du code et noter chaque écart dans le rapport."
