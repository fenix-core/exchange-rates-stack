# Proyecciones financieras

> Análisis de costos, break-even, escenarios de revenue y recuperación de mano de obra. **Estas son proyecciones, no garantías** — los caveats al final son tan importantes como los números. Revisar y actualizar trimestralmente con datos reales.
>
> Última actualización: **2026-05-03** — agregados pricing por ciclo (trimestral 10%, semestral 15%, anual 20%), columnas de proyección 3/6/12 meses, sección de CAC/LTV/retention.

## Supuestos base

### Pricing al cliente (sin impuestos)

**Plan mensual base:**

| Producto | Precio bruto | Fee Stripe (2.9% + $0.30) | **Net** |
|---|---|---|---|
| Plan Developer (API) | $4 / mes | $0.42 | **$3.58** |
| Plan End User (API) | $5 / mes | $0.45 | **$4.55** |
| Plugin (Shopify/PrestaShop/WooCommerce) | $5 / mes | $0.45 | **$4.55** |
| Mix 50/50 API (avg dev + end user) | — | — | **$4.06** |

### Pricing por ciclo de facturación (descuentos sobre el precio mensual)

| Ciclo | Descuento | Cobro | Frecuencia/año |
|---|---|---|---|
| Mensual | 0% | precio mensual base | 12 cobros |
| Trimestral | 10% | (precio × 3) × 0.90 | 4 cobros |
| Semestral | 15% | (precio × 6) × 0.85 | 2 cobros |
| Anual | 20% | (precio × 12) × 0.80 | 1 cobro |

**Resultado neto por usuario y ciclo (después de fees Stripe):**

| Producto | Mensual | Trimestral (3 mo) | Semestral (6 mo) | Anual (12 mo) |
|---|---|---|---|---|
| **Developer ($4 base)** | $3.58 / mes | $10.19 / 3 mo | $19.51 / 6 mo | $36.99 / año |
|   *equivalente mensual* | $3.58 | $3.40 | $3.25 | $3.08 |
| **End User ($5 base)** | $4.55 / mes | $12.81 / 3 mo | $24.46 / 6 mo | $46.31 / año |
|   *equivalente mensual* | $4.55 | $4.27 | $4.08 | $3.86 |
| **Plugin ($5 base)** | $4.55 / mes | $12.81 / 3 mo | $24.46 / 6 mo | $46.31 / año |
|   *equivalente mensual* | $4.55 | $4.27 | $4.08 | $3.86 |
| **Mix 50/50 API** | $4.06 / mes | $11.50 / 3 mo | $21.99 / 6 mo | $41.65 / año |
|   *equivalente mensual* | $4.06 | $3.83 | $3.66 | $3.47 |

**Trade-off del descuento:**
- Plan **anual** vs mensual para End User: cliente paga $48 vs $60 (ahorra $12), empresa cobra $46.31 vs $54.60 ($8.29 menos por usuario/año).
- A cambio: cash up-front, churn casi cero durante el período pagado, menos fallas de cobro, menos overhead de soporte facturación.
- **Estrategia:** ofrecer el descuento, pero diseñar el flujo para que el "default seleccionado" sea el ciclo intermedio (semestral), maximizando lock-in sin perder tanto margen como anual.

> **⚠️ Impuestos NO incluidos.** Los precios mostrados son pre-tax. Si el cliente requiere factura formal:
> - Venezuela IVA 16%
> - Argentina IVA 21%
> - México IVA 16%
> - Colombia IVA 19%
> - Chile IVA 19%
> - USA sales tax variable por estado (0-9.5%)
> - EU VAT variable por país (17-27%)
>
> Estrategia recomendada: precio mostrado al usuario = pre-tax. Al invoice se agrega tax según jurisdicción (Stripe Tax automatiza esto, fee adicional ~0.5%). Para usuarios sin factura formal (consumidores finales) el precio mostrado es final.

### Costos infra por tier

| Tier | Cuándo aplicar | Setup | Costo total/mes |
|---|---|---|---|
| **1** | 0 - ~5,000 usuarios activos | 1× Cloud VPS 20 (todo en uno) | **$7.60** |
| **2** | 5k - ~50k usuarios | 2× Cloud VPS 20 (app separada de DB) | **$14.31** |
| **3** | 50k - ~100k usuarios | Cloud VPS 30 (app) + Cloud VPS 20 (DB) | **$21.03** |
| **4** | 100k+ | Multi-VPS, LB dedicado, vertical scaling PG | ~$50-100 |

(Incluye VPS Contabo + dominio Cloudflare amortizado. DNS/CDN/R2/GHCR/Docker Hub/GitHub Actions = $0.)

### Costos variables por usuario

- **Payment processing:** ~3% del revenue (ya descontado en columna "Net" arriba).
- **Email transaccional:** $0 si Postfix self-hosted; ~$0.0001/email si outsourced. Despreciable.
- **Bandwidth:** $0 hasta 32 TB/mes (límite VPS Contabo). Imposible llegar a esto con respuestas JSON ~1KB.

### Mano de obra

Asumida en **$1,600/mes** (≈ 20 hrs/semana × $20/hr). Este número se usa para dos cálculos distintos en este doc:

- **Como inversión inicial:** "¿En cuántos meses recupero $1,600 de setup?" (one-time investment, recover from monthly net profit).
- **Como costo recurrente:** "¿Mi profit mensual cubre $1,600 de labor sustentable?" (ongoing).

---

## Break-even y multiplicadores de revenue

### Mix 50/50 (API only, sin ads ni plugins)

> Columnas adicionales asumen **billing mensual** y muestran el net acumulado durante 3, 6 y 12 meses al ritmo del objetivo. Para ver el impacto si los usuarios optan por planes trimestral/semestral/anual con descuento, ver sección "Impacto del ciclo de facturación" más abajo.

| Objetivo | Rev/mes necesario | **Usuarios** | Tier | **Trim. (×3)** | **Sem. (×6)** | **Anual (×12)** |
|---|---|---|---|---|---|---|
| Break-even | $7.60 | 2 | 1 | $22.80 | $45.60 | $91.20 |
| 2× revenue | $15.20 | 4 | 1 | $45.60 | $91.20 | $182.40 |
| 3× revenue | $22.80 | 6 | 1 | $68.40 | $136.80 | $273.60 |
| 4× revenue | $30.40 | 8 | 1 | $91.20 | $182.40 | $364.80 |
| 5× revenue | $38.00 | 10 | 1 | $114.00 | $228.00 | $456.00 |
| **10× revenue** | $76.00 | **19** | 1 | $228.00 | $456.00 | $912.00 |

> Estos números son triviales porque la infra es ultra-barata. Las tablas de "objetivos meaningful" abajo son más útiles para decisiones de negocio.

### 100% End Users ($5/mo, net $4.55) — usuarios para profit objetivo

| Net profit/mes | **Usuarios** | Tier | Costo | **Trim. (×3)** | **Sem. (×6)** | **Anual (×12)** |
|---|---|---|---|---|---|---|
| $100 | 24 | 1 | $7.60 | $300 | $600 | $1,200 |
| $500 | 112 | 1 | $7.60 | $1,500 | $3,000 | $6,000 |
| $1,000 | 222 | 1 | $7.60 | $3,000 | $6,000 | $12,000 |
| $5,000 | 1,103 | 1 | $7.60 | $15,000 | $30,000 | $60,000 |
| **$10,000 (10× labor)** | **2,200** | 1 | $7.60 | $30,000 | $60,000 | $120,000 |
| $50,000 | 11,003 | 2 | $14.31 | $150,000 | $300,000 | $600,000 |
| $100,000 | 22,005 | 2 | $14.31 | $300,000 | $600,000 | $1,200,000 |

### 100% Developers ($4/mo, net $3.58) — usuarios para profit objetivo

| Net profit/mes | **Usuarios** | Tier | Costo | **Trim. (×3)** | **Sem. (×6)** | **Anual (×12)** |
|---|---|---|---|---|---|---|
| $100 | 30 | 1 | $7.60 | $300 | $600 | $1,200 |
| $500 | 142 | 1 | $7.60 | $1,500 | $3,000 | $6,000 |
| $1,000 | 282 | 1 | $7.60 | $3,000 | $6,000 | $12,000 |
| $5,000 | 1,398 | 1 | $7.60 | $15,000 | $30,000 | $60,000 |
| **$10,000 (10× labor)** | **2,795** | 1 | $7.60 | $30,000 | $60,000 | $120,000 |
| $50,000 | 13,975 | 2 | $14.31 | $150,000 | $300,000 | $600,000 |
| $100,000 | 27,949 | 2 | $14.31 | $300,000 | $600,000 | $1,200,000 |

### Mix 50/50 (avg net $4.06) — usuarios para profit objetivo

| Net profit/mes | **Usuarios** | Tier | Costo | **Trim. (×3)** | **Sem. (×6)** | **Anual (×12)** |
|---|---|---|---|---|---|---|
| $100 | 27 | 1 | $7.60 | $300 | $600 | $1,200 |
| $500 | 125 | 1 | $7.60 | $1,500 | $3,000 | $6,000 |
| $1,000 | 248 | 1 | $7.60 | $3,000 | $6,000 | $12,000 |
| $5,000 | 1,233 | 1 | $7.60 | $15,000 | $30,000 | $60,000 |
| **$10,000 (10× labor)** | **2,464** | 1 | $7.60 | $30,000 | $60,000 | $120,000 |
| $50,000 | 12,318 | 2 | $14.31 | $150,000 | $300,000 | $600,000 |
| $100,000 | 24,634 | 2 | $14.31 | $300,000 | $600,000 | $1,200,000 |

---

## Proyección publicidad — Web (AdSense / Ezoic LATAM)

Asumiendo eRPM **$5-10** (rango LATAM finance niche, no invasivo, sin +18) y **~3 page views por visita única**.

| Visitantes únicos/mes | Page views/mes | Revenue @ $5 eRPM | Revenue @ $10 eRPM |
|---|---|---|---|
| 1,000 | 3,000 | $15 | $30 |
| 10,000 | 30,000 | $150 | $300 |
| 50,000 | 150,000 | $750 | $1,500 |
| 100,000 | 300,000 | $1,500 | $3,000 |
| 500,000 | 1,500,000 | $7,500 | $15,000 |
| 1,000,000 | 3,000,000 | $15,000 | $30,000 |

> **Restar ~30-40%** por usuarios con ad-blocker (común en VE/AR).

## Proyección publicidad — Mobile App (AdMob LATAM)

Asumiendo: 5 sesiones/usuario/mes, 2 banner impressions/sesión, 1 intersticial cada 3 sesiones. eCPM banner $0.50-1.50, intersticial $3-8.

| Usuarios activos mensuales | Banner impressions | Intersticial | **Revenue mid (banner $1, int $5)** |
|---|---|---|---|
| 1,000 | 10,000 | 1,667 | $18 |
| 10,000 | 100,000 | 16,667 | $183 |
| 50,000 | 500,000 | 83,333 | $917 |
| 100,000 | 1,000,000 | 166,667 | $1,833 |
| 500,000 | 5,000,000 | 833,333 | $9,167 |
| 1,000,000 | 10,000,000 | 1,666,667 | $18,333 |

**Versión sin ads ($1.99 one-time o $0.99/mo IAP):**
- Si 5% de usuarios pagan ad-free a $1.99 one-time, amortizado en 12 meses = $0.166/mo por convertido.
- 100k usuarios × 5% × $0.166 = $830/mo adicional.

## Proyección plugins ($5/mo)

Net por plugin: **$4.55** (después de fees Stripe). Conversión esperada: **1-2% de visitantes web** del nicho fintech adoptan plugin.

| Plugins activos | Revenue bruto/mes | **Net/mes** |
|---|---|---|
| 50 | $250 | $228 |
| 100 | $500 | $455 |
| 500 | $2,500 | $2,275 |
| 1,000 | $5,000 | $4,550 |
| 5,000 | $25,000 | $22,750 |
| 10,000 | $50,000 | $45,500 |

**Calcular conversión esperada según tráfico web:**
- 10k visitantes/mes → 100-200 plugins activos → $455-910 net/mes
- 100k visitantes/mes → 1,000-2,000 plugins → $4,550-9,100 net/mes
- 500k visitantes/mes → 5,000-10,000 plugins → $22,750-45,500 net/mes

---

## Escenarios combinados (todas las líneas de revenue)

### Escenario A — Año 1 conservador

| Línea | Volumen | Net/mes | Trim. (×3) | Sem. (×6) | Anual (×12) |
|---|---|---|---|---|---|
| Suscripciones API mix 50/50 | 100 usuarios | $406 | $1,218 | $2,436 | $4,872 |
| Web ads | 5k visitantes únicos/mes | $50 | $150 | $300 | $600 |
| Mobile ads | 2k usuarios activos | $37 | $111 | $222 | $444 |
| Plugins | 20 activos | $91 | $273 | $546 | $1,092 |
| **Total revenue net** | | **$584** | **$1,752** | **$3,504** | **$7,008** |
| **Costos infra** | Tier 1 | -$8 | -$24 | -$48 | -$96 |
| **Net profit** | | **$576/mes** | **$1,728** | **$3,456** | **$6,912** |

### Escenario B — Año 2 crecimiento

| Línea | Volumen | Net/mes | Trim. (×3) | Sem. (×6) | Anual (×12) |
|---|---|---|---|---|---|
| Suscripciones API mix 50/50 | 1,000 usuarios | $4,060 | $12,180 | $24,360 | $48,720 |
| Web ads | 50k visitantes/mes | $750 | $2,250 | $4,500 | $9,000 |
| Mobile ads | 20k activos | $367 | $1,101 | $2,202 | $4,404 |
| Plugins | 200 activos | $910 | $2,730 | $5,460 | $10,920 |
| **Total revenue net** | | **$6,087** | **$18,261** | **$36,522** | **$73,044** |
| **Costos infra** | Tier 2 | -$14 | -$42 | -$84 | -$168 |
| **Net profit** | | **$6,073/mes** | **$18,219** | **$36,438** | **$72,876** |

### Escenario C — Año 3 escala

| Línea | Volumen | Net/mes | Trim. (×3) | Sem. (×6) | Anual (×12) |
|---|---|---|---|---|---|
| Suscripciones API mix 50/50 | 10,000 usuarios | $40,600 | $121,800 | $243,600 | $487,200 |
| Web ads | 200k visitantes/mes | $3,000 | $9,000 | $18,000 | $36,000 |
| Mobile ads | 100k activos | $1,833 | $5,499 | $10,998 | $21,996 |
| Plugins | 1,000 activos | $4,550 | $13,650 | $27,300 | $54,600 |
| **Total revenue net** | | **$49,983** | **$149,949** | **$299,898** | **$599,796** |
| **Costos infra** | Tier 2-3 | -$21 | -$63 | -$126 | -$252 |
| **Net profit** | | **$49,962/mes** | **$149,886** | **$299,772** | **$599,544** |

### Escenario D — Año 4-5 madurez

| Línea | Volumen | Net/mes | Trim. (×3) | Sem. (×6) | Anual (×12) |
|---|---|---|---|---|---|
| Suscripciones API mix 50/50 | 50,000 usuarios | $203,000 | $609,000 | $1,218,000 | $2,436,000 |
| Web ads | 500k visitantes/mes | $7,500 | $22,500 | $45,000 | $90,000 |
| Mobile ads | 500k activos | $9,167 | $27,501 | $55,002 | $110,004 |
| Plugins | 5,000 activos | $22,750 | $68,250 | $136,500 | $273,000 |
| **Total revenue net** | | **$242,417** | **$727,251** | **$1,454,502** | **$2,909,004** |
| **Costos infra** | Tier 3-4 | -$50 | -$150 | -$300 | -$600 |
| **Net profit** | | **$242,367/mes** | **$727,101** | **$1,454,202** | **$2,908,404** |

---

## Impacto del ciclo de facturación (cuando los usuarios eligen plan con descuento)

Las tablas de arriba asumen **billing mensual** (precio máximo por usuario). Si los usuarios optan por planes con descuento (trimestral/semestral/anual), la empresa recibe **menos revenue por usuario** pero gana **cash up-front + lock-in**.

### Revenue anual por usuario según ciclo elegido

| Producto | Anual c/billing mensual | Anual c/billing trimestral | Anual c/billing semestral | Anual c/billing anual |
|---|---|---|---|---|
| Developer | $42.96 | $40.76 (-5.1%) | $39.02 (-9.2%) | $36.99 (-13.9%) |
| End User | $54.60 | $51.24 (-6.2%) | $48.92 (-10.4%) | $46.31 (-15.2%) |
| Plugin | $54.60 | $51.24 (-6.2%) | $48.92 (-10.4%) | $46.31 (-15.2%) |
| Mix 50/50 API | $48.78 | $46.00 (-5.7%) | $43.98 (-9.8%) | $41.65 (-14.6%) |

### Anual revenue para 1,000 usuarios mix 50/50 según mix de ciclos

Estrategia hipotética: **20% mensual, 40% semestral, 40% anual** (semestral como default sugerido en checkout, anual como upsell).

| Ciclo | Usuarios | Revenue anual / usuario | Subtotal anual |
|---|---|---|---|
| Mensual | 200 | $48.78 | $9,756 |
| Semestral | 400 | $43.98 | $17,592 |
| Anual | 400 | $41.65 | $16,660 |
| **Total** | **1,000** | — | **$44,008/año** ($3,667/mes promedio) |

Comparativa contra "todos en mensual":
- 100% mensual (1,000 users): $48,780/año = **$4,065/mes** promedio
- Mix 20/40/40 propuesto: $44,008/año = **$3,667/mes** promedio
- **Diferencia: -$398/mes** (menos margen pero +$32k cash up-front al inicio del año por los planes anuales).

### Cash flow ventaja del billing anual

Si 100 End Users contratan plan **anual** en enero:
- Cash recibido enero: 100 × $46.31 = **$4,631 up-front**
- Cash recibido febrero-diciembre: $0
- Total año: $4,631

Si los mismos 100 contratan plan **mensual**:
- Cash recibido cada mes: 100 × $4.55 = $455
- Total año: $5,460
- Pero distribuido en 12 cobros, expuesto a churn mensual

**Ventaja del anual:** $4,631 disponible inmediato para reinvertir en marketing/infra; cero churn durante 12 meses; cero overhead de cobros fallidos.

**Desventaja:** $829/año menos por cliente. Total acumulado a 1,000 clientes/año: $829k menos revenue (pero $4.6M up-front vs $5.5M distribuido).

### Recomendación operativa

- **Default sugerido en checkout: Semestral.** Punto medio entre lock-in y margen.
- **Anual como upsell explícito** ("ahorrá $12 más con plan anual") — la gente paga lo que ya decidió pagar.
- **Mensual disponible** sin penalty visible — usuarios indecisos no salen de la página.
- **Trimestral opcional** — para usuarios que quieren probar más de 1 mes pero no comprometerse a 6.

---

## Estrategia de adquisición y retención (CAC, LTV, payback)

### Definiciones

| Métrica | Fórmula | Para qué sirve |
|---|---|---|
| **CAC** (Customer Acquisition Cost) | Gasto marketing/ventas ÷ usuarios adquiridos | Cuánto cuesta sumar un cliente nuevo |
| **LTV** (Lifetime Value) | ARPU ÷ churn rate | Cuánto vale un cliente en toda su vida |
| **LTV / CAC ratio** | LTV ÷ CAC | Salud del modelo (3:1 mínimo, 5:1 excelente) |
| **CAC Payback Period** | CAC ÷ revenue mensual por usuario | Meses para recuperar lo invertido en captarlo |
| **Churn rate** | Usuarios perdidos / usuarios activos al inicio del período | Velocidad de pérdida |

### CAC esperado por canal (LATAM, realistic)

| Canal | CAC estimado | Volumen escalable | Fit con nuestro nicho |
|---|---|---|---|
| **Organic SEO** (blog, docs, schema.org) | $0-3 | Alto (largo plazo) | ⭐⭐⭐⭐⭐ devs buscan "API tasa BCV" |
| **Stack Overflow / Reddit / dev.to** | $0-2 | Medio | ⭐⭐⭐⭐ devs activos ahí |
| **Telegram/WhatsApp grupos finanzas LATAM** | $1-5 | Medio | ⭐⭐⭐⭐ usuarios finales muy activos |
| **YouTube tutoriales** (cómo integrar) | $5-15 (tiempo de producir) | Alto | ⭐⭐⭐⭐ |
| **Referral program** (10-20% commission) | $3-15 | Alto si vira | ⭐⭐⭐ |
| **Google Ads** (keywords nicho LATAM) | $20-100 | Limitado | ⭐⭐ caro, baja conversión |
| **Meta Ads** (FB/IG) | $15-60 | Alto | ⭐⭐⭐ end users sí, devs no |
| **Affiliate marketplace plugins** | $0 (revenue share) | Alto si Shopify/PrestaShop traen tráfico | ⭐⭐⭐⭐⭐ |
| **Cold outreach a fintechs LATAM** | $50-200 (tiempo) | Bajo volumen, alto valor | ⭐⭐⭐⭐ Enterprise tier |

**CAC blended esperado** (mix orgánico + algo paid): **$5-15 por usuario** en early stage.

### LTV por plan y ciclo

Asumiendo churn rates típicas de SaaS:

| Plan / Ciclo | Churn rate asumido | Lifetime promedio | **LTV** |
|---|---|---|---|
| Developer mensual | 5%/mes | 20 meses | **$71.60** |
| Developer mensual | 10%/mes (high churn) | 10 meses | $35.80 |
| Developer trimestral | 15%/trimestre (~5%/mes) | 20 meses | **$67.93** |
| Developer semestral | 20%/semestre (~3.6%/mes) | ~28 meses | **$91.05** |
| Developer anual | 20%/año (~1.8%/mes) | 5 años | **$184.95** |
| End User mensual | 5%/mes | 20 meses | **$91.00** |
| End User mensual | 10%/mes | 10 meses | $45.50 |
| End User trimestral | 15%/trimestre | 20 meses | **$85.40** |
| End User semestral | 20%/semestre | ~28 meses | **$114.15** |
| End User anual | 20%/año | 5 años | **$231.55** |
| End User anual | 10%/año (best case) | 10 años | $463.10 |
| Plugin anual | 25%/año (plugins churn más) | 4 años | **$185.24** |

**Insight clave:** lock-in anual triplica el LTV típico vs mensual. Por eso vale la pena descontar 20%.

### LTV / CAC ratio

| Plan @ CAC $10 | LTV | Ratio | Salud |
|---|---|---|---|
| Developer mensual | $71.60 | 7:1 | ✅ Excelente |
| Developer anual | $184.95 | 18:1 | 🚀 Insano (típico bootstrap LATAM) |
| End User mensual | $91.00 | 9:1 | ✅ Excelente |
| End User anual | $231.55 | 23:1 | 🚀 Insano |
| Plugin anual | $185.24 | 18:1 | 🚀 Insano |

| Plan @ CAC $50 (paid ads) | LTV | Ratio | Salud |
|---|---|---|---|
| Developer mensual | $71.60 | 1.4:1 | ❌ Inviable |
| Developer anual | $184.95 | 3.7:1 | ✅ Sano |
| End User mensual | $91.00 | 1.8:1 | ⚠️ Marginal |
| End User anual | $231.55 | 4.6:1 | ✅ Excelente |

**Conclusión:** mientras CAC se mantenga ≤ $15 (orgánico-heavy), cualquier plan es viable. Para escalar con paid ads (CAC $30-50+), **solo el plan anual cierra los números**.

### CAC Payback Period

Cuánto tardás en recuperar lo invertido en captar al cliente.

| CAC | Plan mensual | Plan trimestral | Plan semestral | Plan anual |
|---|---|---|---|---|
| **$5** | 1.1 mes | 0.4 cobros (instantáneo) | 0.2 cobros | 0.1 cobro (instantáneo) |
| **$10** | 2.2 meses | 0.8 cobros | 0.4 cobros | 0.2 cobro |
| **$20** | 4.4 meses | 1.6 cobros | 0.8 cobros | 0.4 cobro |
| **$50** | 11 meses | 3.9 cobros | 2 cobros | 1.1 cobros |
| **$100** | 22 meses ❌ | 7.8 cobros ❌ | 4.1 cobros | 2.2 cobros |

**Plan anual con CAC ≤ $30 tiene payback instantáneo en el primer cobro** — máxima palanca para reinvertir.

### Retention: tácticas concretas (priorizadas por ROI)

| # | Táctica | Esfuerzo | Impacto en churn | Cuándo implementar |
|---|---|---|---|---|
| 1 | **Onboarding técnico interactivo** (curl ready en docs, copy-paste API key live) | Medio | -2-5% | Fase 3 |
| 2 | **Quickstart por caso de uso** (Shopify, Excel, n8n, Power BI) | Medio | -3-5% | Fase 3 |
| 3 | **Email "tu key se usó por primera vez 🎉"** + tutorial siguiente paso | Bajo | -1-2% | Fase 3 |
| 4 | **Activación temprana**: track first API call within 24h, notify si no llega | Medio | -2-4% | Fase 3 |
| 5 | **Notificación "tu key vencerá en 7 días"** antes de renovación | Bajo | -1-3% | Fase 3 |
| 6 | **Bot Telegram con alertas premium** (re-engage usuarios inactivos) | Alto | -2-5% | Fase 6 |
| 7 | **Dashboard de uso visible** (ven que SÍ usan, justifica seguir pagando) | Medio | -3-7% | Fase 5 |
| 8 | **Survey at-churn** (pregunta por qué se va, segmentar razones) | Bajo | aprende para mejorar | Fase 4 |
| 9 | **Win-back campaign** (60 días post-churn: "te extrañamos, 30% off para volver") | Bajo | recover 10-15% de churned | Fase 5 |
| 10 | **Loyalty discount** (clientes 12+ meses: extender descuento o features extra) | Bajo | -1-2% | Fase 6 |

**Bench mark:** SaaS B2C bien-ejecutado churn 3-5% mensual. SaaS B2B (devs) típicamente 1-3% mensual. Sin esfuerzo activo de retention, esperá 8-15% mensual (catastrófico).

### Cohort analysis (tracking obligatorio desde día 1)

Métricas a trackear por cohorte mensual:

- **D1, D7, D30 activation rate** — % que hace primera API call dentro de ese plazo.
- **Monthly retention curve** — % activos al mes 1, 2, 3, ... (Mixpanel/Amplitude estilo).
- **Revenue retention** (NRR/GRR) — más importante que user retention; mide si los que quedan upgradean.
- **Churn por razón** (autoreportado en cancel survey).
- **Tiempo entre signup y primera cobro de pago** (predictor fuerte de retention).

Implementación: tabla `usage_events` (Fase 3+) con `(api_key_id, event_type, ts)`. Queries SQL semanales generan estos reportes. Sin necesidad de Mixpanel/Amplitude (paid SaaS, prohibidos por ADR 0007).

### Métricas health a watcher mensualmente

| Métrica | Verde | Amarillo | Rojo |
|---|---|---|---|
| Monthly churn (mensual plans) | < 5% | 5-10% | > 10% |
| Annual churn | < 15% | 15-30% | > 30% |
| LTV/CAC ratio | > 3 | 1.5-3 | < 1.5 |
| CAC Payback | < 6 meses | 6-12 meses | > 12 meses |
| Net Revenue Retention | > 100% | 90-100% | < 90% |
| % usuarios en plan anual | > 40% | 20-40% | < 20% |
| Activation rate D7 | > 60% | 40-60% | < 40% |

Si cualquier métrica entra en **rojo 2 meses seguidos** → emergencia de producto, no problema de marketing.

---

## Recuperación de mano de obra ($1,600)

### Como inversión one-time (setup inicial $1,600 a recuperar)

Meses para recuperar suponiendo el net profit de cada escenario va íntegro a recuperar la inversión:

| Escenario | Net profit/mes | **Meses para recuperar $1,600** |
|---|---|---|
| A — Año 1 conservador | $576 | **2.8 meses** |
| B — Año 2 crecimiento | $6,073 | **0.27 meses** (~8 días) |
| C — Año 3 escala | $49,962 | **0.03 meses** (~1 día) |
| D — Año 4-5 madurez | $242,367 | **0.007 meses** (~5 horas) |

**Comparativa por línea individual** (cuándo cada stream solo recupera $1,600):

| Stream solo | Volumen para $1,600/mes | Meses para recuperar $1,600 |
|---|---|---|
| API mix 50/50 | 394 usuarios | 1 mes |
| API end users | 352 usuarios | 1 mes |
| API developers | 447 usuarios | 1 mes |
| Web ads ($7 eRPM) | 76k visitantes/mes | 1 mes |
| Mobile ads | 87k usuarios activos | 1 mes |
| Plugins | 352 plugins activos | 1 mes |

### Como costo recurrente ongoing ($1,600/mes de labor sustentable)

¿Cuándo el net profit cubre los $1,600/mes de labor?

| Escenario | Net profit/mes | Cubre labor $1,600 | **Surplus después de labor** |
|---|---|---|---|
| A — Año 1 conservador | $576 | ❌ No (-$1,024) | — |
| B — Año 2 crecimiento | $6,073 | ✅ Sí | **+$4,473/mes** |
| C — Año 3 escala | $49,962 | ✅ Sí | **+$48,362/mes** |
| D — Año 4-5 madurez | $242,367 | ✅ Sí | **+$240,767/mes** |

**Punto crítico:** salir del Escenario A requiere agregar usuarios. Para cubrir labor sustentable ($1,600/mes), el negocio necesita alcanzar **mínimo ~395 usuarios API mix 50/50** o equivalente combinando líneas.

---

## Tabla de equivalencias rápidas

¿Cuántos de cada cosa necesito para cubrir $1,600/mes (labor)?

| Stream | Usuarios/clientes/visitantes |
|---|---|
| Solo API mix 50/50 | 394 usuarios |
| Solo API end users | 352 usuarios |
| Solo API developers | 447 usuarios |
| Solo plugins | 352 plugins activos |
| Solo web ads (eRPM $7) | 76k visitantes únicos/mes |
| Solo mobile ads (mid eCPM) | 87k usuarios activos |
| Mix balanceado (¼ cada uno) | ~88 API users + ~88 plugins + ~19k web visitors + ~22k mobile users |

---

## Caveats honestos

1. **Estos números asumen que los usuarios EXISTEN.** El bottleneck real no es infra — es **adquisición**. Conseguir 1k-10k usuarios pagantes en VE/LATAM requiere marketing, contenido, presencia en Stack Overflow, blogs técnicos, partnerships. No es lineal con el tiempo.

2. **eRPM publicidad es muy variable.** Cité rango conservador para LATAM. En finance niche puede ser mayor (más demanda anunciante), o menor (más ad-blocker). Empezar y medir 3 meses antes de proyectar agresivo.

3. **Conversión Free → Paid en APIs developer-focused es típicamente 1-5%.** Si tenés 1,000 usuarios Free, esperá 10-50 paid. Diseñar el Free tier para que **muerda** sin matar el negocio (1k req/mes es restrictivo lo justo).

4. **Mano de obra real puede ser mayor.** Asumí $1,600/mo (20h/semana × $20/h). Si dedicás más horas o tu hora vale más, ajustar. Si el proyecto es side-hustle nocturno, el número es opportunity cost (lo que dejarías de ganar haciendo otra cosa).

5. **Customer support a escala** — cuando llegás a 1,000+ usuarios pagantes, vas a necesitar tiempo (o herramientas) para soporte. Considéralo cost variable a partir de ese punto. Estimación: ~30 min/cliente/mes para 1% de los clientes con tickets.

6. **Churn** — modelos SaaS típicamente tienen 5-10% churn mensual. Para mantener 1,000 usuarios netos necesitás adquirir ~50-100/mes nuevos. No proyecté esto. Es la causa #1 de proyecciones que no se cumplen.

7. **Tax / compliance** — ver supuestos arriba. Si facturás formal a clientes EU/USA, hay overhead de compliance (VAT MOSS, sales tax nexus). Stripe Tax automatiza pero cobra ~0.5% extra. Considerar a partir de $5k MRR.

8. **Riesgo regulatorio** — un banco central podría enviar cease-and-desist por scraping. Mitigación: revisar TOS antes de Fase 2 y tener un legal review presupuestado (no incluido aquí).

9. **Riesgo plataforma plugins** — Shopify cobra 20% revenue share en su marketplace. Si vendés directo desde tu sitio, evitás eso pero perdés discovery. PrestaShop addons one-time pricing reduce LTV pero da plata up-front.

10. **Mi proyección Año 4-5 ($242k/mes) es optimista.** A esa escala empezás a competir con jugadores grandes (Bloomberg API, Frankfurter, ExchangeRate-API). Realidad probable: si el producto es bueno, plateau alrededor de $20-50k/mo en LATAM antes de necesitar internacionalizar.

---

## Cómo usar este doc

- **Cada trimestre:** actualizar con datos reales de usuarios pagantes, eRPM medido, conversión real.
- **Antes de cada decisión de inversión** (contratar dev, comprar herramienta, lanzar campaña marketing): consultar los escenarios y ver si la inversión está justificada por el tier actual.
- **Cuando llegues a un trigger de tier** (5k usuarios → necesidad de DB split): este doc te dice cuál es el costo del upgrade y cuántos usuarios extra cubren ese costo.
- **NO usar como predicción de futuro.** Usar como herramienta de análisis "what-if" para tomar decisiones.

## Referencias

- Plan de monetización high-level: [`monetization.md`](monetization.md).
- Detalle billing técnico (Stripe, MercadoPago, planes): [`../specs/10-billing.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/10-billing.md).
- Costos infra fuente: [`../decisions/0008-infrastructure.md`](../decisions/0008-infrastructure.md).
- Política de herramientas (por qué cero costo SaaS): [`../decisions/0007-only-free-tools.md`](../decisions/0007-only-free-tools.md).
