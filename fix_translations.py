import re

translations = {
    'es': 'Descargar en App Store',
    'en': 'Download on the App Store',
    'pt': 'Baixar na App Store',
    'zh': '? App Store ??',
    'fr': 'Télécharger dans l\'App Store',
    'hi': 'App Store ?? ??????? ????',
    'de': 'Im App Store herunterladen',
    'ja': 'App Store ???????',
    'ko': 'App Store?? ????',
    'ru': '????????? ? App Store',
    'it': 'Scarica su App Store',
    'zh_hk': '? App Store ??',
    'ar': '????? ?? App Store',
    'id': 'Unduh di App Store'
}

def fix_html_files(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()

    for lang, trans in translations.items():
        # Find the block for the language
        pattern_lang = r'(\b' + lang + r':\s*\{)(.*?)(\},|^\s*\})'
        
        def replacer_lang(match):
            prefix = match.group(1)
            block = match.group(2)
            suffix = match.group(3)
            
            # If btnIos is already there, replace it
            if re.search(r'btnIos:\s*".*?"', block):
                block = re.sub(r'btnIos:\s*".*?"', f'btnIos: "{trans}"', block)
            else:
                # Insert it after btnPlay
                block = re.sub(r'(btnPlay:\s*".*?",)', r'\1\n                btnIos: "' + trans + '",', block)
            
            return prefix + block + suffix
            
        content = re.sub(pattern_lang, replacer_lang, content, count=1, flags=re.DOTALL | re.MULTILINE)
        
    with open(filepath, 'w', encoding='utf-8') as f:
        f.write(content)

fix_html_files('C:/Users/aleja/StudioProjects/SegurCel/web/index.html')
fix_html_files('C:/Users/aleja/StudioProjects/SegurCel/web/landing.html')

# Now fix navbar.js
def fix_navbar(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
        
    for lang, trans in translations.items():
        pattern_lang = r'(\b' + lang + r':\s*\{)(.*?)(\},|^\s*\})'
        
        def replacer_lang(match):
            prefix = match.group(1)
            block = match.group(2)
            suffix = match.group(3)
            
            # Replace ios: "..."
            block = re.sub(r'ios:\s*".*?"', f'ios: "{trans}"', block)
            return prefix + block + suffix
            
        content = re.sub(pattern_lang, replacer_lang, content, count=1, flags=re.DOTALL | re.MULTILINE)
        
    with open(filepath, 'w', encoding='utf-8') as f:
        f.write(content)

fix_navbar('C:/Users/aleja/StudioProjects/SegurCel/web/navbar.js')

print("Fix completed successfully")
