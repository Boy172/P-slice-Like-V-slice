import sys
p=sys.argv[1]+'/flxanimate/display/FlxAnimateFilterRenderer.hx'
t=open(p,encoding='utf-8',newline='').read()
nl='\r\n' if '\r\n' in t else '\n'
t=t.replace('\r\n','\n')
original=t

def swap(old,new):
    global t
    if old not in t:
        raise SystemExit('flxanimate: no se encontro el codigo a parchear: '+old)
    t=t.replace(old,new,1)

if 'Context3DRenderer' not in t:
    t=t.replace('OpenGLRenderer','Context3DRenderer')
    start=t.index('var gl = renderer.__gl;',t.index('function graphicstoBitmapData'))
    marker='gl.UNSIGNED_BYTE, bmp.image.data);'
    end=t.index(marker,start)+len(marker)
    body=t[start:end]
    t=t[:start]+'if (context.isOpenGL)\n\t\t{\n\t\t'+body+'\n\t\t}'+t[end:]

if 'isRenderTarget' not in t:
    start=t.index('var gl = renderer.__gl;',t.index('public function applyFilter'))
    marker='bitmap.__textureVersion = -1;'
    end=t.index(marker,start)+len(marker)
    body=t[start:end]
    t=t[:start]+'if (renderer.__context3D.isOpenGL)\n\t\t\t{\n\t\t\t'+body+'\n\t\t\t}'+t[end:]

    swap('var bitmap3 = target2;\n',
        'var bitmap3 = target2;\n\n'
        '\t\tif (renderer.__context3D.isBGFX)\n'
        '\t\t{\n'
        '\t\t\tif (bitmap != null) bitmap.isRenderTarget = true;\n'
        '\t\t\tif (bitmap2 != null) bitmap2.isRenderTarget = true;\n'
        '\t\t\tif (bitmap3 != null) bitmap3.isRenderTarget = true;\n'
        '\t\t}\n')
    swap('\t\trenderer.__setRenderTarget(bmp);\n\t\tcontext.setRenderToTexture(bmp.getTexture(context));\n',
        '\t\tif (context.isBGFX) bmp.isRenderTarget = true;\n\n'
        '\t\trenderer.__setRenderTarget(bmp);\n\t\tcontext.setRenderToTexture(bmp.getTexture(context));\n\n'
        '\t\tif (context.isBGFX) context.clear(0, 0, 0, 0, 0, 0, Context3DClearMask.COLOR);\n')

if t==original:
    print('flxanimate ya esta parcheado')
else:
    open(p,'w',encoding='utf-8',newline='').write(t.replace('\n',nl))
    print('flxanimate parcheado')
