# Audit OWASP Top 10 pour VS Code

Fait passer le projet ouvert au test **OWASP Top 10 (2021)** avec Claude Code.

- Bouton **🛡 OWASP** dans la barre d'état (en bas à gauche).
- Clic droit sur un dossier → **Auditer ce projet (OWASP Top 10)**.
- Palette (Ctrl+Maj+P) → **OWASP: Auditer ce projet**, **OWASP: Auditer ce projet avec tests sur une URL…**, **OWASP: Ouvrir le dernier rapport d'audit**.

L'audit s'ouvre dans un terminal Claude Code. Il produit `docs/securite/audit-owasp-<AAAA-MM>.md` et propose les corrections.

Prérequis : Claude Code installé et le plugin `owasp-top10` installé (`claude plugin marketplace add spring-sa0/owasp-top10-audit` puis `claude plugin install owasp-top10@owasp-top10-audit --scope user`).
