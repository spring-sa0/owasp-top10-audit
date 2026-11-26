const vscode = require('vscode');
const path = require('path');
const fs = require('fs');
const os = require('os');

/** Trouve claude.exe même s'il n'est pas dans le PATH (installation native ou binaire de l'extension Claude Code). */
function trouverClaude() {
  const conf = (vscode.workspace.getConfiguration('owaspTop10').get('commandeClaude') || '').trim();
  if (conf) return conf;
  const exe = process.platform === 'win32' ? 'claude.exe' : 'claude';
  const candidats = [path.join(os.homedir(), '.local', 'bin', exe)];
  const dossierExt = path.join(os.homedir(), '.vscode', 'extensions');
  try {
    fs.readdirSync(dossierExt).filter(d => d.startsWith('anthropic.claude-code-')).sort().reverse()
      .forEach(d => candidats.push(path.join(dossierExt, d, 'resources', 'native-binary', exe)));
  } catch (_) { /* pas de dossier d'extensions */ }
  return candidats.find(c => fs.existsSync(c));
}

/** Dossier à auditer : celui cliqué dans l'explorateur, sinon le dossier ouvert (au choix s'il y en a plusieurs). */
async function dossierCible(uri) {
  if (uri && uri.fsPath) return uri.fsPath;
  const dossiers = vscode.workspace.workspaceFolders || [];
  if (dossiers.length === 0) {
    vscode.window.showWarningMessage('Ouvrez d\'abord le dossier de l\'application à auditer.');
    return undefined;
  }
  if (dossiers.length === 1) return dossiers[0].uri.fsPath;
  const choix = await vscode.window.showWorkspaceFolderPick({ placeHolder: 'Application à auditer' });
  return choix && choix.uri.fsPath;
}

function lancer(dossier, url) {
  const claude = trouverClaude();
  if (!claude) {
    vscode.window.showErrorMessage('Claude Code introuvable. Installez-le ou indiquez le chemin de claude.exe dans le réglage « owaspTop10.commandeClaude ».');
    return;
  }
  const consigne = url ? `/owasp-top10:audit ${url}` : '/owasp-top10:audit';
  // Claude est le programme du terminal : pas de dépendance au PATH ni au shell (PowerShell, cmd, bash)
  const terminal = vscode.window.createTerminal({
    name: 'Audit OWASP — ' + path.basename(dossier),
    cwd: dossier,
    shellPath: claude,
    shellArgs: [consigne],
    iconPath: new vscode.ThemeIcon('shield'),
  });
  terminal.show();
}

function activate(context) {
  context.subscriptions.push(
    vscode.commands.registerCommand('owaspTop10.audit', async uri => {
      const dossier = await dossierCible(uri);
      if (dossier) lancer(dossier);
    }),

    vscode.commands.registerCommand('owaspTop10.auditUrl', async uri => {
      const dossier = await dossierCible(uri);
      if (!dossier) return;
      const url = await vscode.window.showInputBox({
        title: 'Audit OWASP Top 10',
        prompt: 'URL de l\'instance locale ou de test (jamais la production)',
        value: vscode.workspace.getConfiguration('owaspTop10').get('urlParDefaut'),
        validateInput: v => /^https?:\/\/\S+$/.test(v.trim()) ? undefined : 'URL http(s) attendue',
      });
      if (url) lancer(dossier, url.trim());
    }),

    vscode.commands.registerCommand('owaspTop10.ouvrirRapport', async () => {
      const fichiers = await vscode.workspace.findFiles('**/docs/securite/audit-owasp-*.md', '**/node_modules/**', 50);
      if (fichiers.length === 0) {
        vscode.window.showInformationMessage('Aucun rapport d\'audit OWASP dans ce projet. Lancez d\'abord « Auditer ce projet ».');
        return;
      }
      fichiers.sort((a, b) => b.fsPath.localeCompare(a.fsPath));
      await vscode.commands.executeCommand('markdown.showPreview', fichiers[0]);
    }),
  );

  const bouton = vscode.window.createStatusBarItem(vscode.StatusBarAlignment.Left, 50);
  bouton.text = '$(shield) OWASP';
  bouton.tooltip = 'Auditer ce projet (OWASP Top 10)';
  bouton.command = 'owaspTop10.audit';
  bouton.show();
  context.subscriptions.push(bouton);
}

function deactivate() {}

module.exports = { activate, deactivate };
