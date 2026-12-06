// Arma la carpeta "dist" con SOLO lo que debe verse en internet (las pantallas, el logo y ia-cliente.js).
// Los documentos internos, el servidor y las notas del proyecto NO se publican.
import { cpSync, rmSync, mkdirSync, readdirSync, writeFileSync } from 'node:fs';
rmSync('dist', { recursive: true, force: true });
mkdirSync('dist');
for (const f of readdirSync('.')) if (f.endsWith('.html') || ['ia-cliente.js', 'frases-arte.js', 'vl-config.js', 'vl-datos.js', 'vl-registro.js', 'vl-legal.js', 'vl-legal.css', 'vl-app.css', 'vl-camino.js', 'vl-avisos.js', 'vl-editor-foto.js', 'vl-diseno.js', 'sw.js', 'manifest.webmanifest'].includes(f)) cpSync(f, 'dist/' + f);
cpSync('logo', 'dist/logo', { recursive: true });
cpSync('vendor', 'dist/vendor', { recursive: true });
// Reglas para Cloudflare Pages (equivalen a netlify.toml): página principal y enlaces de tienda
writeFileSync('dist/_redirects', ['/ /app-vendedor.html 200', '/t/* /tienda-demo.html 200', ''].join('\n'));
console.log('dist listo');
