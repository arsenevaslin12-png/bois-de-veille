from pathlib import Path
for d in ['jeu/tex','jeu/arbres']:
    for f in Path(d).glob("*.import"):
        t=f.read_text(encoding="utf-8")
        t=t.replace("mipmaps/generate=false","mipmaps/generate=true")
        if f.name=="branches.png.import":
            t=t.replace("mipmaps/preserve_alpha_test_coverage=false","mipmaps/preserve_alpha_test_coverage=true").replace("mipmaps/alpha_test_threshold=0.5","mipmaps/alpha_test_threshold=0.38")
        f.write_text(t,encoding="utf-8")
p=Path('jeu/export_presets.cfg')
p.write_text(p.read_text(encoding="utf-8").split('[preset.0.options]')[0]+'[preset.0.options]\ncustom_template/release="../work/moteur/windows_release_x86_64.exe"\nbinary_format/embed_pck=false\napplication/modify_resources=false\n',encoding="utf-8")
