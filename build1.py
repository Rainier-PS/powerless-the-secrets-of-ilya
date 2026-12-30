import re,glob
h=open('dist/index.html').read()
js=open(glob.glob('dist/assets/*.js')[0]).read().replace('</script','<\\/script')
h=re.sub(r'<script type="module"[^>]*></script>|<script[^>]*voice\.js"></script>','',h)
voice=open('public/voice.js').read()
h=h.replace('</body>','<script>(()=>{"use strict";'+js+'})()</script><script>'+voice+'</script></body>')
open('/mnt/user-data/outputs/powerless-ilya.html','w').write(h)
