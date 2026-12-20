param([int]$Size = 512, [string]$SourcePath)
$ErrorActionPreference = 'Stop'
if ($Size -lt 1 -or $Size -gt 512 -or ($Size -band ($Size - 1)) -ne 0) { throw 'Size must be a power of two up to 512.' }
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;
public static class MinimapBlpResize {
    class Entry { public int Key, R, G, B, N; public long SR, SG, SB; }
    static byte[] Pixels(Bitmap b) {
        var d=b.LockBits(new Rectangle(0,0,b.Width,b.Height),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
        try { var result=new byte[b.Width*b.Height*4]; for(int y=0;y<b.Height;y++) Marshal.Copy(IntPtr.Add(d.Scan0,y*d.Stride),result,y*b.Width*4,b.Width*4); return result; }
        finally { b.UnlockBits(d); }
    }
    static Bitmap Scale(Image source,int size) {
        var b=new Bitmap(size,size,PixelFormat.Format32bppArgb);
        using(var g=Graphics.FromImage(b)) using(var a=new ImageAttributes()) {
            g.CompositingMode=CompositingMode.SourceCopy;
            g.InterpolationMode=InterpolationMode.HighQualityBicubic;
            g.PixelOffsetMode=PixelOffsetMode.HighQuality;
            a.SetWrapMode(WrapMode.TileFlipXY);
            g.DrawImage(source,new Rectangle(0,0,size,size),0,0,source.Width,source.Height,GraphicsUnit.Pixel,a);
        }
        return b;
    }
    static int Range(List<Entry> box,out int channel) {
        int r=box.Max(e=>e.R)-box.Min(e=>e.R),g=box.Max(e=>e.G)-box.Min(e=>e.G),b=box.Max(e=>e.B)-box.Min(e=>e.B);
        channel=r>=g&&r>=b?0:g>=b?1:2; return Math.Max(r,Math.Max(g,b));
    }
    public static void ConvertFile(string input,string output,string preview,int size,byte[] sourcePixels) {
        byte[] original=File.ReadAllBytes(input);
        if(System.Text.Encoding.ASCII.GetString(original,0,4)!="BLP1"||BitConverter.ToUInt32(original,4)!=0) throw new Exception("Expected BLP1 JPEG input.");
        int header=checked((int)BitConverter.ToUInt32(original,156)),offset=checked((int)BitConverter.ToUInt32(original,28)),length=checked((int)BitConverter.ToUInt32(original,92));
        if(header<2||160L+header>original.Length||offset<160+header||offset+(long)length>original.Length) throw new Exception("Invalid source JPEG ranges.");
        var jpeg=new byte[header+length]; Array.Copy(original,160,jpeg,0,header); Array.Copy(original,offset,jpeg,header,length);
        var mips=new List<byte[]>();
        int width=(int)BitConverter.ToUInt32(original,12),height=(int)BitConverter.ToUInt32(original,16);
        if(sourcePixels.Length!=width*height*4)throw new Exception("Invalid raw source pixels.");
        using(var source=new Bitmap(width,height,PixelFormat.Format32bppArgb)) {
            var locked=source.LockBits(new Rectangle(0,0,width,height),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb);
            try{for(int y=0;y<height;y++)Marshal.Copy(sourcePixels,y*width*4,IntPtr.Add(locked.Scan0,y*locked.Stride),width*4);}finally{source.UnlockBits(locked);}
            for(int n=size;n>=1;n/=2) using(var scaled=Scale(source,n)) mips.Add(Pixels(scaled));
        }
        var hist=new Dictionary<int,Entry>();
        foreach(var pixels in mips) for(int p=0;p<pixels.Length;p+=4) {
            int b=pixels[p],g=pixels[p+1],r=pixels[p+2],key=((r>>3)<<10)|((g>>3)<<5)|(b>>3);
            Entry e; if(!hist.TryGetValue(key,out e)) { e=new Entry{Key=key}; hist.Add(key,e); }
            e.N++; e.SR+=r;e.SG+=g;e.SB+=b;
        }
        foreach(var e in hist.Values) {e.R=(int)(e.SR/e.N);e.G=(int)(e.SG/e.N);e.B=(int)(e.SB/e.N);}
        var boxes=new List<List<Entry>> {hist.Values.ToList()};
        while(boxes.Count<256) {
            int chosen=-1,channel=0; long best=-1;
            for(int k=0;k<boxes.Count;k++) if(boxes[k].Count>1) {int c;int range=Range(boxes[k],out c);long score=boxes[k].Sum(e=>(long)e.N)*range*range;if(score>best){best=score;chosen=k;channel=c;}}
            if(chosen<0)break;
            var box=boxes[chosen].OrderBy(e=>channel==0?e.R:channel==1?e.G:e.B).ToList();
            long half=box.Sum(e=>(long)e.N)/2,total=0;int cut=1;
            for(int k=0;k<box.Count-1;k++){total+=box[k].N;cut=k+1;if(total>=half)break;}
            boxes[chosen]=box.Take(cut).ToList(); boxes.Add(box.Skip(cut).ToList());
        }
        var palette=new Color[256];
        for(int k=0;k<boxes.Count;k++){long n=boxes[k].Sum(e=>(long)e.N);palette[k]=Color.FromArgb(255,(int)(boxes[k].Sum(e=>e.SR)/n),(int)(boxes[k].Sum(e=>e.SG)/n),(int)(boxes[k].Sum(e=>e.SB)/n));}
        var cache=new Dictionary<int,byte>(); var levels=new List<byte[]>();
        foreach(var pixels in mips){var indices=new byte[pixels.Length/4];for(int p=0;p<indices.Length;p++){
            int b=pixels[4*p],g=pixels[4*p+1],r=pixels[4*p+2],key=(r<<16)|(g<<8)|b;byte selected;
            if(!cache.TryGetValue(key,out selected)){int best=int.MaxValue,idx=0;for(int k=0;k<boxes.Count;k++){int dr=r-palette[k].R,dg=g-palette[k].G,db=b-palette[k].B,dist=dr*dr+dg*dg+db*db;if(dist<best){best=dist;idx=k;}}selected=(byte)idx;cache[key]=selected;}indices[p]=selected;
        }levels.Add(indices);}
        // Warcraft III BLP1 indexed, opaque, complete mip chain; BGRA palette.
        using(var file=File.Create(output))using(var w=new BinaryWriter(file)){
            w.Write(new byte[]{66,76,80,49});w.Write(1);w.Write(0);w.Write(size);w.Write(size);w.Write(5);w.Write(1);
            int position=156+1024;for(int k=0;k<16;k++){w.Write(k<levels.Count?position:0);if(k<levels.Count)position+=levels[k].Length;}
            for(int k=0;k<16;k++)w.Write(k<levels.Count?levels[k].Length:0);
            foreach(var c in palette){w.Write(c.B);w.Write(c.G);w.Write(c.R);w.Write((byte)255);}foreach(var level in levels)w.Write(level);
        }
        // Read back every level from disk before replacement; preview comes from encoded data.
        var encoded=File.ReadAllBytes(output);int end=1180;
        for(int k=0,n=size;k<levels.Count;k++,n=Math.Max(1,n/2)){
            int start=BitConverter.ToInt32(encoded,28+4*k),count=BitConverter.ToInt32(encoded,92+4*k);
            if(start!=end||count!=n*n||start+(long)count>encoded.Length)throw new Exception("Invalid encoded mipmap "+k);end=start+count;
        }
        if(end!=encoded.Length)throw new Exception("Unexpected trailing data.");
        using(var image=new Bitmap(size,size)){
            int start=BitConverter.ToInt32(encoded,28);
            for(int y=0;y<size;y++)for(int x=0;x<size;x++){int p=156+4*encoded[start+y*size+x];image.SetPixel(x,y,Color.FromArgb(255,encoded[p+2],encoded[p+1],encoded[p]));}
            image.Save(preview,ImageFormat.Png);
        }
    }
}
'@
$workspace=Split-Path -Parent $PSScriptRoot
$selection=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'local-tools.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$project=Join-Path $workspace $selection.project
$asset=Join-Path $project 'resource\war3mapMap.blp'
if (-not $SourcePath) { $SourcePath=$asset }
$original=[IO.File]::ReadAllBytes($SourcePath)
if ([Text.Encoding]::ASCII.GetString($original,0,4) -ne 'BLP1' -or [BitConverter]::ToUInt32($original,4) -ne 0) { throw 'Source must be BLP1 JPEG.' }
$header=[BitConverter]::ToUInt32($original,156)
$offset=[BitConverter]::ToUInt32($original,28)
$length=[BitConverter]::ToUInt32($original,92)
$jpeg=New-Object byte[] ($header+$length)
[Array]::Copy($original,160,$jpeg,0,$header)
[Array]::Copy($original,$offset,$jpeg,$header,$length)
$jpegStream=New-Object IO.MemoryStream(,$jpeg)
try {
    $decoder=[Windows.Media.Imaging.BitmapDecoder]::Create($jpegStream,[Windows.Media.Imaging.BitmapCreateOptions]::PreservePixelFormat,[Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
    $frame=$decoder.Frames[0]
    if ($frame.Format -ne [Windows.Media.PixelFormats]::Cmyk32) { throw 'Expected four raw JPEG components.' }
    if ($frame.PixelWidth -ne [BitConverter]::ToUInt32($original,12) -or $frame.PixelHeight -ne [BitConverter]::ToUInt32($original,16)) { throw 'BLP/JPEG dimensions disagree.' }
    $raw=New-Object byte[] ($frame.PixelWidth*$frame.PixelHeight*4)
    $frame.CopyPixels($raw,($frame.PixelWidth*4),0)
    # BLP JPEG stores BGRA, not CMYK. WIC exposes inverted components; avoid CMYK color conversion.
    for ($i=0;$i -lt $raw.Length;$i++) { $raw[$i]=255-$raw[$i] }
    for ($i=3;$i -lt $raw.Length;$i+=4) { if ($raw[$i] -ne 255) { throw 'This minimap has transparency; opaque conversion is not appropriate.' } }
} finally { $jpegStream.Dispose() }
$backup=Join-Path $project ('.vscode\backups\minimap-'+$Size+'-'+(Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Path $backup -Force | Out-Null
Copy-Item -LiteralPath $asset -Destination (Join-Path $backup 'war3mapMap.blp')
$candidate=Join-Path $backup ('war3mapMap-'+$Size+'.blp')
$preview=Join-Path $workspace ('logs\minimap-'+$Size+'-preview.png')
[MinimapBlpResize]::ConvertFile($SourcePath,$candidate,$preview,$Size,$raw)
Copy-Item -LiteralPath $candidate -Destination $asset -Force
[ordered]@{asset=$asset;width=$Size;height=$Size;format='BLP1 indexed';mipLevels=([int][Math]::Log($Size,2)+1);backup=$backup;originalBackup=$SourcePath;sha256=(Get-FileHash -LiteralPath $asset).Hash;preview=$preview} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $workspace 'logs\minimap-resize.json') -Encoding UTF8
Get-Content -LiteralPath (Join-Path $workspace 'logs\minimap-resize.json')
