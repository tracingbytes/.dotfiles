#!/usr/bin/env bash
# Pack fedora-mac-theme/ into a .vsix (it's just a zip) without needing node or vsce.
set -euo pipefail
cd "$(dirname "$0")"
out="$PWD/fedora-mac-theme.vsix"; tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/extension"; cp -r fedora-mac-theme/. "$tmp/extension/"
cat > "$tmp/extension.vsixmanifest" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011">
  <Metadata>
    <Identity Language="en-US" Id="fedora-mac-theme" Version="1.0.0" Publisher="fedora-mac"/>
    <DisplayName>Fedora Mac</DisplayName>
    <Description xml:space="preserve">Navy and Fedora blue colour theme</Description>
    <Categories>Themes</Categories>
    <Properties><Property Id="Microsoft.VisualStudio.Code.Engine" Value="^1.80.0"/></Properties>
  </Metadata>
  <Installation><InstallationTarget Id="Microsoft.VisualStudio.Code"/></Installation>
  <Dependencies/>
  <Assets><Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true"/></Assets>
</PackageManifest>
XML
cat > "$tmp/[Content_Types].xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension=".json" ContentType="application/json"/>
  <Default Extension=".vsixmanifest" ContentType="text/xml"/>
</Types>
XML
rm -f "$out"; (cd "$tmp" && python3 -c "
import zipfile,os
z=zipfile.ZipFile('$out','w',zipfile.ZIP_DEFLATED)
for root,_,files in os.walk('.'):
    for f in files:
        p=os.path.join(root,f); z.write(p, os.path.relpath(p,'.'))
z.close()")
echo "$out"
