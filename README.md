# SCN COBRANZAS V1

Primera versión funcional para GitHub Pages. Incluye una demostración local completa de la experiencia del vendedor y una vista inicial de Administración.

## Incluido
- Identidad visual SCN con los logos entregados.
- Inicio móvil con métricas y prioridades.
- Clientes agrupados por cliente y PDV.
- Búsqueda por cliente, PDV, dirección y factura.
- Clientes cercanos mediante geolocalización del navegador.
- Nueva cobranza en 4 pasos: PDV, facturas, recibo físico, medios de pago y confirmación.
- Validación `total facturas = total recibo = total medios de pago`.
- Rendición semanal, cierre manual y estado bloqueado.
- Control individual de recibos.
- Observaciones y vista de Administración.
- PWA básica para instalación en teléfono.
- `supabase-schema.sql` con estructura y políticas RLS iniciales.

## Importante
La app inicia en **modo demostración** y utiliza datos sintéticos en `app.js` y almacenamiento local del navegador. No contiene información real de clientes ni credenciales de Supabase.

## Cómo probar
1. Subir el contenido de esta carpeta a un repositorio de GitHub.
2. Activar GitHub Pages desde la rama principal y carpeta raíz.
3. Abrir el sitio publicado. La geolocalización requiere HTTPS, que GitHub Pages proporciona.
4. Usar el selector lateral para alternar entre Vendedor y Administración.

También puede abrirse con un servidor local. Abrir `index.html` directamente puede limitar el Service Worker y la ubicación según el navegador.

## Antes de conectar Supabase
Faltan las definiciones financieras pendientes:
- pagos parciales;
- varias facturas por recibo;
- facturas de distintos PDV;
- pagos a cuenta y excedentes;
- facturas no presentes en el corte diario;
- datos obligatorios para transferencias, cheques y retenciones;
- operación multiempresa.

Cuando estas reglas estén definidas, debe agregarse una función transaccional de Supabase para registrar cada cobranza de manera atómica e idempotente. No se recomienda permitir inserciones directas desde el navegador a las tablas financieras.

## Archivos
- `index.html`: interfaz.
- `styles.css`: diseño adaptable.
- `app.js`: lógica de demostración.
- `config.js`: configuración futura de Supabase.
- `supabase-schema.sql`: esquema inicial para revisión.
- `manifest.webmanifest` y `sw.js`: instalación PWA y caché de interfaz.
- `assets/`: logos SCN.


### Acceso biométrico / Passkeys
- `auth.js` incorpora registro y acceso mediante WebAuthn en dispositivos compatibles.
- La app no recibe ni almacena huellas o rostros.
- En esta demo, la credencial se verifica localmente para probar la experiencia.
- Producción requiere desafío y verificación criptográfica en Supabase Edge Function o servicio equivalente.
- Se incluye alternativa de ingreso en modo demostración.

### Archivos de privacidad
- `privacy.html`
- `SECURITY-PRIVACY.md`
- `.gitignore`


## V1.3
- Diseño responsive unificado para teléfono, tablet, notebook y escritorio.
- Listas y prioridades ya no superponen importe, vencimiento y datos del cliente.
- Nueva evidencia del recibo: tomar foto con cámara trasera o subir JPG, PNG, WEBP o PDF.
- Validación demostrativa de formato y tamaño máximo de 10 MB.
- En producción los archivos deberán guardarse en Supabase Storage privado, no en GitHub ni localStorage.


## V1.4 - Lectura asistida de comprobantes
- Flujo de análisis para fotos y PDF adjuntos.
- Campos propuestos: tipo, importe, fecha, referencia, entidad y cliente sugerido.
- Coincidencia contra clientes y saldos visibles del vendedor.
- Alertas para operaciones pendientes, programadas, rechazadas o canceladas.
- Botón de demostración claramente identificado mientras el endpoint OCR no está configurado.
- `config.js` incorpora `documentAnalysisEndpoint`.
- La confirmación humana continúa siendo obligatoria.
