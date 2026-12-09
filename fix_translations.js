const fs = require('fs');
const translations = {
    'es': 'Descargar en App Store', 'en': 'Download on the App Store', 'pt': 'Baixar na App Store',
    'zh': '在 App Store 下载', 'fr': 'Télécharger dans l\'App Store', 'hi': 'App Store पर डाउनलोड करें',
    'de': 'Im App Store herunterladen', 'ja': 'App Store でダウンロード', 'ko': 'App Store에서 다운로드',
    'ru': 'Загрузить в App Store', 'it': 'Scarica su App Store', 'zh_hk': '在 App Store 下載',
    'ar': 'تنزيل من App Store', 'id': 'Unduh di App Store'
};
function fixHtmlFiles(filepath) {
    let content = fs.readFileSync(filepath, 'utf8');
    for (const [lang, trans] of Object.entries(translations)) {
        const langRegex = new RegExp(`(\\b${lang}:\\s*\\{)([\\s\\S]*?)(\\},|\\s*\\}\\s*$)`);
        content = content.replace(langRegex, (match, prefix, block, suffix) => {
            if (/btnIos:\s*".*?"/.test(block)) {
                block = block.replace(/btnIos:\s*".*?"/, `btnIos: "${trans}"`);
            } else {
                block = block.replace(/(btnPlay:\s*".*?",)/, `$1\n                btnIos: "${trans}",`);
            }
            return prefix + block + suffix;
        });
    }
    fs.writeFileSync(filepath, content, 'utf8');
}
fixHtmlFiles('C:/Users/aleja/StudioProjects/SegurCel/web/index.html');
fixHtmlFiles('C:/Users/aleja/StudioProjects/SegurCel/web/landing.html');
function fixNavbar(filepath) {
    let content = fs.readFileSync(filepath, 'utf8');
    for (const [lang, trans] of Object.entries(translations)) {
        const langRegex = new RegExp(`(\\b${lang}:\\s*\\{)([\\s\\S]*?)(\\},|\\s*\\}\\s*$)`);
        content = content.replace(langRegex, (match, prefix, block, suffix) => {
            block = block.replace(/ios:\s*".*?"/, `ios: "${trans}"`);
            return prefix + block + suffix;
        });
    }
    fs.writeFileSync(filepath, content, 'utf8');
}
fixNavbar('C:/Users/aleja/StudioProjects/SegurCel/web/navbar.js');
console.log('Done!');
