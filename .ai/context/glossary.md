# glossary.md — Glosario del dominio

> Términos específicos del dominio que aparecen en el código y los docs.

## Bancos centrales y reguladores

| Sigla | Significado | País | Uso |
|---|---|---|---|
| **BCV** | Banco Central de Venezuela | VE | Publica tasa oficial USD/VES, EUR/VES, CNY/VES, RUB/VES, TRY/VES |
| **BCRA** | Banco Central de la República Argentina | AR | Tasa USD/ARS oficial |
| **Banrep** | Banco de la República de Colombia | CO | TRM (tasa representativa del mercado) |
| **Banxico** | Banco de México | MX | Tipo de cambio oficial USD/MXN |
| **BCRP** | Banco Central de Reserva del Perú | PE | Tasa USD/PEN |
| **BCCh** | Banco Central de Chile | CL | Dólar observado |
| **BCR** | Banco Central de Reserva de El Salvador / Banco Central de Costa Rica (depende contexto) | SV / CR | TC oficial |
| **BCB** | Banco Central de Bolivia | BO | Tasa fija USD/BOB |

## Monedas

| Code | Nombre | País |
|---|---|---|
| **VES** | Bolívar Soberano | Venezuela |
| **USD** | Dólar estadounidense | USA |
| **EUR** | Euro | Eurozona |
| **CNY** | Yuan chino | China |
| **RUB** | Rublo ruso | Rusia |
| **TRY** | Lira turca | Turquía |
| **ARS** | Peso argentino | Argentina |
| **COP** | Peso colombiano | Colombia |
| **MXN** | Peso mexicano | México |
| **PEN** | Sol peruano | Perú |
| **CLP** | Peso chileno | Chile |
| **BOB** | Boliviano | Bolivia |
| **USDT** | Tether (cripto pegada al USD) | - |
| **BTC** | Bitcoin | - |

## Términos de mercado

| Término | Significado |
|---|---|
| **MMV / TCMMV** | Tipo de cambio de la moneda de mayor valor: la tasa más alta entre las que publica el BCV. Del 31/12/2026 al 31/12/2028, la Unidad Tributaria (UT) vale lo mismo (Gaceta 7.120 Extraordinario) |
| **Tasa de cambio** | Precio de una moneda expresado en otra |
| **Base currency** | Moneda denominador en la cotización (ej. en USD/VES, USD es base) |
| **Quote currency** | Moneda numerador (en USD/VES, VES es quote) |
| **Inverted rate** | `1 / rate` — útil para mostrar "cuánto vale 1 VES en USD" |
| **TRM** | Tasa Representativa del Mercado (Colombia) |
| **P2P** | Peer-to-peer — exchanges como Binance P2P donde usuarios negocian directamente |
| **Spread** | Diferencia entre precio de compra y de venta |
| **Volatilidad** | Magnitud del cambio en un período |
| **Scraping** | Extracción automatizada de datos de páginas HTML |

## Términos de la app

| Término | Significado en este proyecto |
|---|---|
| **Provider** | Fuente de tasas (BCV, BCRA, casa de cambio, exchange...). Implementa trait `ExchangeProvider`. |
| **Rate** | Una tasa de cambio publicada por un provider en un momento (`published_at`). |
| **Validity window** | Período `valid_from..valid_until` durante el cual una tasa publicada está vigente para uso comercial. |
| **Validity rule** | Regla declarativa (JSONB) que define cómo calcular el validity window de una tasa. |
| **Source hash** | Hash del contenido raw de la fuente, para detectar "no cambió". |
| **Retry policy** | Configuración de reintentos: `max_attempts`, `base_delay_s`, `max_delay_s`, `jitter`. |
| **API key** | Credencial de cliente con formato `xrk_live_<prefix>_<secret>`. |
| **Plugin key** | Credencial emitida tras compra de un plugin (Shopify/PrestaShop). |
| **Developer License** | Plan que permite emitir subkeys para clientes propios. |
| **Country scope** | Lista de países (ISO2) que una key puede consultar. |
| **Quota** | Límite de requests (diario o mensual) según plan. |

## Convenciones VE específicas

- **"Dólar BCV"** = tasa oficial publicada por BCV.
- **"Dólar paralelo"** = tasa de mercado P2P (no oficial). No confundir con BCV.
- **"Tasa de la próxima fecha"** = la tasa que BCV publica jueves 16:00 VE para vigencia desde viernes 00:00. La gente local la consulta para planificar pagos del fin de semana.
- **"Acta BCV"** = en la página oficial, cada publicación se asocia a un acta. Útil para auditoría.

## Acrónimos técnicos

| Sigla | Significado |
|---|---|
| **ADR** | Architecture Decision Record |
| **DTO** | Data Transfer Object (representación API, distinta del modelo de dominio) |
| **HMAC** | Hash-based Message Authentication Code (firma de webhooks) |
| **JWT** | JSON Web Token |
| **TTL** | Time To Live (expiración de cache) |
| **UPSERT** | Insert or Update (`ON CONFLICT DO UPDATE` en Postgres) |
| **CDC** | Change Data Capture |
| **SLO** | Service Level Objective |
| **SLA** | Service Level Agreement |
