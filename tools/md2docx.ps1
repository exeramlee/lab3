param(
    [Parameter(Mandatory = $true)][string]$Source,
    [Parameter(Mandatory = $true)][string]$Output,
    [Parameter(Mandatory = $true)][string]$ProjectRoot
)
# Simple markup -> DOCX converter (no external dependencies).
# Report formatting: TNR 14pt, line 1.25, indent 1cm, justified, margins 2cm,
# page numbers from page 2.
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Esc([string]$s) {
    return $s.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;')
}

function Runs([string]$text, [string]$rpr) {
    # **bold** segments
    $parts = $text -split '\*\*'
    $out = ''
    for ($i = 0; $i -lt $parts.Count; $i++) {
        if ($parts[$i] -eq '') { continue }
        $bold = ''
        if ($i % 2 -eq 1) { $bold = '<w:b/>' }
        $out += '<w:r><w:rPr>' + $rpr + $bold + '</w:rPr><w:t xml:space="preserve">' + (Esc $parts[$i]) + '</w:t></w:r>'
    }
    return $out
}

function Para([string]$text, [string]$jc, [int]$firstLine, [int]$left, [int]$line, [string]$rpr, [string]$extra) {
    $ind = '<w:ind w:left="' + $left + '" w:firstLine="' + $firstLine + '"/>'
    $ppr = '<w:pPr>' + $extra + '<w:spacing w:before="0" w:after="0" w:line="' + $line + '" w:lineRule="auto"/>' + $ind + '<w:jc w:val="' + $jc + '"/></w:pPr>'
    return '<w:p>' + $ppr + (Runs $text $rpr) + '</w:p>'
}

$body = New-Object System.Text.StringBuilder
$images = New-Object System.Collections.ArrayList
$bodyRpr = '<w:rFonts w:ascii="Times New Roman" w:hAnsi="Times New Roman" w:cs="Times New Roman"/><w:sz w:val="28"/><w:szCs w:val="28"/>'
$boldRpr = $bodyRpr + '<w:b/>'
$codeRpr = '<w:rFonts w:ascii="Courier New" w:hAnsi="Courier New" w:cs="Courier New"/><w:sz w:val="19"/><w:szCs w:val="19"/>'

$tblRows = New-Object System.Collections.ArrayList
$tblWidths = @(950, 3000, 1500, 4176)
function FlushTable {
    if ($tblRows.Count -eq 0) { return }
    $trpr = '<w:rFonts w:ascii="Times New Roman" w:hAnsi="Times New Roman" w:cs="Times New Roman"/><w:sz w:val="24"/><w:szCs w:val="24"/>'
    $x = '<w:tbl><w:tblPr><w:tblW w:w="0" w:type="auto"/><w:tblBorders>'
    foreach ($b in 'top','left','bottom','right','insideH','insideV') { $x += '<w:' + $b + ' w:val="single" w:sz="4" w:space="0" w:color="000000"/>' }
    $x += '</w:tblBorders><w:tblLayout w:type="fixed"/><w:tblCellMar><w:left w:w="70" w:type="dxa"/><w:right w:w="70" w:type="dxa"/></w:tblCellMar></w:tblPr><w:tblGrid>'
    $n = $tblRows[0].Cells.Count
    $widths = $tblWidths
    if ($n -ne 4) { $widths = @(for ($i = 0; $i -lt $n; $i++) { [int](9626 / $n) }) }
    foreach ($w in $widths) { $x += '<w:gridCol w:w="' + $w + '"/>' }
    $x += '</w:tblGrid>'
    foreach ($r in $tblRows) {
        $x += '<w:tr><w:trPr><w:cantSplit/>'
        if ($r.Header) { $x += '<w:tblHeader/>' }
        $x += '</w:trPr>'
        for ($i = 0; $i -lt $r.Cells.Count; $i++) {
            $rp = $trpr
            if ($r.Header) { $rp += '<w:b/>' }
            $x += '<w:tc><w:tcPr><w:tcW w:w="' + $widths[$i] + '" w:type="dxa"/></w:tcPr>' + (Para $r.Cells[$i] 'left' 0 0 240 $rp '') + '</w:tc>'
        }
        $x += '</w:tr>'
    }
    $x += '</w:tbl>'
    [void]$body.Append($x)
    [void]$body.Append((Para '' 'left' 0 0 240 $trpr ''))
    $tblRows.Clear()
}

$lines = [System.IO.File]::ReadAllLines($Source, [System.Text.Encoding]::UTF8)
foreach ($raw in $lines) {
    $l = $raw.TrimEnd()
    if ($l -eq '') { continue }
    if (-not ($l.StartsWith('@tr ') -or $l.StartsWith('@th '))) { FlushTable }
    if ($l.StartsWith('@tr ') -or $l.StartsWith('@th ')) {
        $cells = @($l.Substring(4).Split('|') | ForEach-Object { $_.Trim() })
        [void]$tblRows.Add([pscustomobject]@{ Cells = $cells; Header = $l.StartsWith('@th ') })
    }
    elseif ($l.StartsWith('# ')) {
        [void]$body.Append((Para $l.Substring(2) 'center' 0 0 300 $boldRpr '<w:keepNext/>'))
    }
    elseif ($l.StartsWith('## ')) {
        [void]$body.Append((Para $l.Substring(3) 'left' 0 0 300 $boldRpr '<w:keepNext/>'))
    }
    elseif ($l.StartsWith('@center ')) {
        [void]$body.Append((Para $l.Substring(8) 'center' 0 0 300 $bodyRpr ''))
    }
    elseif ($l.StartsWith('@centerbold ')) {
        [void]$body.Append((Para $l.Substring(12) 'center' 0 0 300 $boldRpr ''))
    }
    elseif ($l.StartsWith('@right ')) {
        [void]$body.Append((Para $l.Substring(7) 'left' 0 5200 300 $bodyRpr ''))
    }
    elseif ($l -eq '@blank') {
        [void]$body.Append((Para '' 'left' 0 0 300 $bodyRpr ''))
    }
    elseif ($l.StartsWith('@img ')) {
        # @img relative/path.png widthCm
        $a = $l.Substring(5).Split(' ')
        $imgPath = Join-Path $ProjectRoot $a[0]
        $bytes = [System.IO.File]::ReadAllBytes($imgPath)
        $pw = ([int]$bytes[16] -shl 24) + ([int]$bytes[17] -shl 16) + ([int]$bytes[18] -shl 8) + [int]$bytes[19]
        $ph = ([int]$bytes[20] -shl 24) + ([int]$bytes[21] -shl 16) + ([int]$bytes[22] -shl 8) + [int]$bytes[23]
        $cx = [int]([double]$a[1] * 360000)
        $cy = [int]($cx * $ph / $pw)
        [void]$images.Add($bytes)
        $n = $images.Count
        $rid = 'rIdImg' + $n
        $drawing = '<w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0"><wp:extent cx="' + $cx + '" cy="' + $cy + '"/><wp:docPr id="' + $n + '" name="Picture ' + $n + '"/><a:graphic xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture"><pic:pic xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"><pic:nvPicPr><pic:cNvPr id="' + $n + '" name="image' + $n + '.png"/><pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed="' + $rid + '"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill><pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="' + $cx + '" cy="' + $cy + '"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing>'
        [void]$body.Append('<w:p><w:pPr><w:keepNext/><w:spacing w:before="120" w:after="0" w:line="240" w:lineRule="auto"/><w:jc w:val="center"/></w:pPr><w:r>' + $drawing + '</w:r></w:p>')
    }
    elseif ($l -eq '@pagebreak') {
        [void]$body.Append('<w:p><w:r><w:br w:type="page"/></w:r></w:p>')
    }
    elseif ($l.StartsWith('@bullet ')) {
        [void]$body.Append((Para ([string][char]0x2013 + ' ' + $l.Substring(8)) 'both' 0 567 300 $bodyRpr ''))
    }
    elseif ($l.StartsWith('@caption ')) {
        [void]$body.Append((Para $l.Substring(9) 'center' 0 0 300 $bodyRpr '<w:keepNext/>'))
    }
    elseif ($l.StartsWith('@pic ')) {
        $border = '<w:pBdr><w:top w:val="dashed" w:sz="6" w:space="12" w:color="808080"/><w:left w:val="dashed" w:sz="6" w:space="4" w:color="808080"/><w:bottom w:val="dashed" w:sz="6" w:space="12" w:color="808080"/><w:right w:val="dashed" w:sz="6" w:space="4" w:color="808080"/></w:pBdr>'
        [void]$body.Append((Para '' 'center' 0 0 300 $bodyRpr ''))
        [void]$body.Append((Para ('[ ' + $l.Substring(5) + ' ]') 'center' 0 0 300 ($bodyRpr + '<w:i/><w:color w:val="808080"/>') ($border + '<w:keepNext/>')))
        [void]$body.Append((Para '' 'center' 0 0 300 $bodyRpr ''))
    }
    elseif ($l.StartsWith('@code ')) {
        $args2 = $l.Substring(6).Split(' ')
        $path = Join-Path $ProjectRoot $args2[0]
        $code = [System.IO.File]::ReadAllLines($path, [System.Text.Encoding]::UTF8)
        if ($args2.Count -ge 3) {
            $s = [int]$args2[1] - 1
            $e = [int]$args2[2] - 1
            $code = $code[$s..$e]
        }
        foreach ($c in $code) {
            $t = $c.Replace("`t", '    ')
            if ($t -eq '') { $t = ' ' }
            [void]$body.Append('<w:p><w:pPr><w:spacing w:before="0" w:after="0" w:line="240" w:lineRule="auto"/><w:ind w:left="0" w:firstLine="0"/><w:jc w:val="left"/></w:pPr><w:r><w:rPr>' + $codeRpr + '</w:rPr><w:t xml:space="preserve">' + (Esc $t) + '</w:t></w:r></w:p>')
        }
        [void]$body.Append((Para '' 'left' 0 0 240 $codeRpr ''))
    }
    else {
        [void]$body.Append((Para $l 'both' 567 0 300 $bodyRpr ''))
    }
}

FlushTable
$ns = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing"'
$sect = '<w:sectPr><w:footerReference w:type="default" r:id="rId2"/><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134" w:header="567" w:footer="567" w:gutter="0"/><w:titlePg/></w:sectPr>'
$doc = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:document ' + $ns + '><w:body>' + $body.ToString() + $sect + '</w:body></w:document>'

$footer = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:ftr ' + $ns + '><w:p><w:pPr><w:jc w:val="center"/></w:pPr><w:r><w:rPr>' + $bodyRpr + '</w:rPr><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:rPr>' + $bodyRpr + '</w:rPr><w:instrText xml:space="preserve"> PAGE </w:instrText></w:r><w:r><w:rPr>' + $bodyRpr + '</w:rPr><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:rPr>' + $bodyRpr + '</w:rPr><w:t>2</w:t></w:r><w:r><w:rPr>' + $bodyRpr + '</w:rPr><w:fldChar w:fldCharType="end"/></w:r></w:p></w:ftr>'
$styles = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:styles ' + $ns + '><w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="Times New Roman" w:hAnsi="Times New Roman" w:cs="Times New Roman" w:eastAsia="Times New Roman"/><w:sz w:val="28"/><w:szCs w:val="28"/><w:lang w:val="uk-UA"/></w:rPr></w:rPrDefault></w:docDefaults><w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/></w:style></w:styles>'
$ct = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Default Extension="png" ContentType="image/png"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/><Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/><Override PartName="/word/footer1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"/></Types>'
$rels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>'
$docRels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer" Target="footer1.xml"/></Relationships>'

$imgRels = ''
for ($k = 1; $k -le $images.Count; $k++) {
    $imgRels += '<Relationship Id="rIdImg' + $k + '" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/image' + $k + '.png"/>'
}
$docRels = $docRels.Replace('</Relationships>', $imgRels + '</Relationships>')
if (Test-Path $Output) { Remove-Item $Output -Force }
$zip = [System.IO.Compression.ZipFile]::Open($Output, 'Create')
$utf8 = New-Object System.Text.UTF8Encoding($false)
function AddEntry($name, $content) {
    $entry = $zip.CreateEntry($name)
    $stream = $entry.Open()
    $bytes = $utf8.GetBytes($content)
    $stream.Write($bytes, 0, $bytes.Length)
    $stream.Dispose()
}
AddEntry '[Content_Types].xml' $ct
AddEntry '_rels/.rels' $rels
AddEntry 'word/document.xml' $doc
AddEntry 'word/styles.xml' $styles
AddEntry 'word/footer1.xml' $footer
for ($k = 1; $k -le $images.Count; $k++) {
    $me = $zip.CreateEntry('word/media/image' + $k + '.png')
    $ms = $me.Open(); $ms.Write($images[$k - 1], 0, $images[$k - 1].Length); $ms.Dispose()
}
AddEntry 'word/_rels/document.xml.rels' $docRels
$zip.Dispose()
Write-Host "Created $Output"
