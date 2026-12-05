# QPM México — Documentación del modelo y escenarios CNBV 2027–2028

*Dirección de Estudios Económicos, Bancomext · 4 de diciembre de 2026*

## Contenido

1. [Resumen ejecutivo](#resumen-ejecutivo)
2. [El modelo](#el-modelo)
3. [Datos](#datos)
4. [Calibración](#calibración)
5. [Decisiones documentadas](#decisiones-documentadas)
6. [Escenarios](#escenarios)
7. [Modelos satélite y traducción a las variables CNBV](#modelos-satélite-y-traducción-a-las-variables-cnbv)
8. [Limitaciones, pendientes y extensiones](#limitaciones-pendientes-y-extensiones)
9. [Anexo: flujo de scripts y bitácora](#anexo-flujo-de-scripts-y-bitácora)

---

## Resumen ejecutivo

El modelo de proyección trimestral (QPM) para México produce los dos escenarios que pide la CNBV para 2027–2028: en el base el PIB crece 1.7% en 2027 y 1.2% en 2028 con inflación convergiendo a 2.9%; en el adverso crece 1.4% y 0.4%, con inflación de hasta 6.4% y la TIIE de Fondeo en 9.3%.

Cifras al cierre de cada año (promedio del cuarto trimestre), salvo el PIB, que es el promedio anual de las variaciones a/a:

| Variable | Base 2027 | Base 2028 | Adverso 2027 | Adverso 2028 | Peor punto del adverso |
| --- | ---: | ---: | ---: | ---: | --- |
| PIB real, % anual (promedio del año) | 1.69 | 1.15 | 1.38 | 0.38 | −0.19 (2028T3) |
| Inflación anual, % | 3.34 | 2.91 | 6.00 | 3.75 | 6.44 (2028T1) |
| TIIE de Fondeo 1 día, % | 6.14 | 5.69 | 9.26 | 7.18 | 9.26 (2027T4) |
| SOFR, % | 3.39 | 3.24 | 4.36 | 4.40 | 4.51 (2028T2) |
| CDS 1Y, pb | 28.2 | 25.9 | 43.2 | 37.4 | 71.1 (2027T3) |
| Tipo de cambio, MXN/USD | 18.87 | 19.20 | 20.76 | 19.51 | 22.69 (2027T3) |
| Inversión fija bruta, % anual | 1.27 | 1.78 | −0.34 | 1.35 | −0.46 (2027T3) |

Mensajes clave:

- **Base:** la inflación regresa a la meta en 2028, Banxico recorta gradualmente a 5.7% y el peso se mantiene en 18.7–19.2. El crecimiento de 2027 (1.7%) queda unas 0.3 pp abajo del consenso (Banxico 2.0%; encuesta de especialistas de noviembre 1.96%) porque el modelo lee una brecha del producto positiva. La diferencia se documenta y no se corrige con juicio.
- **Adverso:** corrección de la burbuja de inteligencia artificial con recesión moderada en EE. UU., escalada geopolítica que eleva la inflación estadounidense e incertidumbre por la renovación del T-MEC que deprecia el peso. Banxico responde con política restrictiva y la economía entra en una recesión leve en 2028.
- **Respaldo:** cada parámetro tiene una referencia de literatura o de datos, y cada choque del adverso proviene de un episodio observado de la muestra.
- **Pendiente antes de entregar:** actualizar tras el FOMC del 8–9 de diciembre de 2026.

---

## El modelo

El QPM es un modelo semiestructural neokeynesiano de economía pequeña y abierta (Berg, Karam y Laxton, 2006), implementado en MATLAB con IRIS Toolbox (versión 20181028). Tiene cuatro ecuaciones de comportamiento para México, un bloque de tendencias y un bloque externo para EE. UU.

Convenciones: `L_` = 100·log; `DLA_` = variación trimestral anualizada; `D4L_` = variación anual; `_BAR` = tendencia; `_GAP` = brecha; `_RW` = EE. UU.; `ss_` = estado estacionario; `SHK_` = choque.

**1. Demanda agregada (curva IS).** La brecha del producto depende de su rezago, de las condiciones monetarias reales y de la brecha de EE. UU.

```math
\hat{y}_t = b_1\,\hat{y}_{t-1} - b_2\,MCI_t + b_3\,\hat{y}^{RW}_t + \varepsilon^{y}_t
```

```math
MCI_t = b_4\,\hat{r}_t + (1-b_4)\,(-\hat{z}_t)
```

donde $\hat{y}$ es la brecha del producto (`L_GDP_GAP`), $\hat{r}$ la brecha de la tasa real (`RR_GAP`) y $\hat{z}$ la brecha del tipo de cambio real (`L_Z_GAP`; un valor positivo es depreciación real).

**2. Inflación (curva de Phillips)** híbrida, con costo marginal real que combina la brecha del producto y la brecha del tipo de cambio real (traspaso), y expectativas con anclaje opcional a la meta.

```math
\pi_t = a_1\,\pi_{t-1} + (1-a_1)\,E_t\pi_{t+1} + a_2\,RMC_t + \varepsilon^{\pi}_t
```

```math
RMC_t = a_3\,\hat{y}_t + (1-a_3)\,\hat{z}_t
```

```math
E_t\pi_{t+1} = a_4\,\pi_{t+1} + (1-a_4)\,\pi^{*}_t
```

donde $\pi$ es la inflación trimestral anualizada (`DLA_CPI`) y $\pi^{*}$ la meta (`D4L_CPI_TAR`).

**3. Regla de política monetaria** tipo Taylor, prospectiva y con suavizamiento.

```math
i_t = g_1\,i_{t-1} + (1-g_1)\left[\bar{r}_t + \pi^{4}_{t+1} + g_2\left(\pi^{4}_{t+4} - \pi^{*}_{t+4}\right) + g_3\,\hat{y}_t\right] + \varepsilon^{i}_t
```

donde $i$ es la tasa de política (`RS`), $\bar{r}$ la tasa real neutral (`RR_BAR`) y $\pi^{4}$ la inflación anual (`D4L_CPI`).

**4. Paridad descubierta de tasas modificada (UIP)**, con un componente adaptativo y premio por riesgo.

```math
s_t = (1-e_1)\,s_{t+1} + e_1\left[s_{t-1} + \tfrac{2}{4}\left(\pi^{*}_t - \pi^{*RW} + \Delta\bar{z}_t\right)\right] + \tfrac{1}{4}\left(-i_t + i^{RW}_t + prem_t\right) + \varepsilon^{s}_t
```

donde $s$ es el tipo de cambio nominal en 100·log (`L_S`) y $\Delta\bar{z}$ la tendencia del tipo de cambio real (`DLA_Z_BAR`).

**Definiciones y tendencias.**

```math
r_t = i_t - \pi^{4}_{t+1} \qquad z_t = s_t + p^{RW}_t - p_t \qquad \Delta\bar{z}_{t+1} = \bar{r}_t - \bar{r}^{RW}_t - prem_t
```

La tasa real usa la inflación esperada (igual para EE. UU.). El premio por riesgo sale como residuo de la paridad de largo plazo. El crecimiento potencial, la tasa real neutral, la tendencia del tipo de cambio real y la meta siguen procesos AR(1) hacia su estado estacionario, por ejemplo:

```math
\Delta\bar{z}_t = \rho_{z}\,\Delta\bar{z}_{t-1} + (1-\rho_{z})\,ss_{\Delta\bar{z}} + \varepsilon^{\bar{z}}_t
```

**Bloque de EE. UU.** Brecha del producto AR(1), observada con la brecha de la CBO; inflación AR(1) hacia 2%; tasa de fondos federales con suavizamiento hacia la tasa neutral más la inflación esperada. La regla de la Fed no responde a la brecha, así que sube con la inflación aunque haya recesión.

```math
i^{RW}_t = \rho_{i}\,i^{RW}_{t-1} + (1-\rho_{i})\left(\bar{r}^{RW}_t + \pi^{4,RW}_{t+1}\right) + \varepsilon^{i,RW}_t
```

**Estimación de estados no observados.** Las brechas y tendencias se obtienen con el filtro de Kalman (suavizado) sobre ocho variables observadas: PIB, INPC, tasa objetivo, tipo de cambio y meta de México; brecha, inflación y tasa de EE. UU.

---

## Datos

La muestra va de 2003T1 a 2026T3, en frecuencia trimestral; todas las series entran como promedio trimestral y en 100·log cuando son niveles.

| Serie (`data.csv`) | Fuente | Tratamiento |
| --- | --- | --- |
| `GDP` PIB real | INEGI, desestacionalizado, base 2018 | Directo |
| `CPI` INPC | INEGI, mensual | Desestacionalizado en R y promediado por trimestre |
| `S` tipo de cambio MXN/USD | Banxico, FIX | Promedio trimestral |
| `RS` tasa de política | Banxico, tasa objetivo | Promedio trimestral |
| `D4L_CPI_TAR` meta de inflación | Banxico | 3% |
| `GDP_RW` PIB real de EE. UU. | BEA (FRED `GDPC1`) | Directo |
| `GDP_RW_POT` PIB potencial de EE. UU. | CBO (FRED `GDPPOT`) | Brecha de EE. UU. = PIB − potencial |
| `CPI_RW` CPI de EE. UU. | BLS (FRED `CPIAUCSL`) | Directo |
| `RS_RW` tasa de fondos federales efectiva | FRED | Promedio trimestral |
| `I` inversión fija bruta | INEGI, oferta y demanda, desestacionalizada, millones de pesos de 2018 (tasa anual) | Solo para el satélite; 2026T3 estimado con el IMFBCF |

**Desestacionalización del INPC.** Replica la especificación de Banxico sobre el índice general mensual desde 2002: X-13 en R (paquete `seasonal`) con descomposición X-11, transformación logarítmica, ARIMA ([1 2 9],1,0)(2,1,0) y valores atípicos aditivos en enero de 2010, 2014 y 2017. Con SEATS la descomposición falla por el modelo con rezagos discontinuos. Verificación: 2026T3 da 1.6% t/t anualizada contra 1.5% de Banxico. El script es `ajuste_inpc.R`.

**Brecha de EE. UU.** Sustituye el filtro HP con ajuste de juicio en 2011–2013 de la versión original por la brecha oficial de la CBO, sin juicio ad hoc.

**Corte de información.** Los resultados usan la serie del PIB previa a la revisión de INEGI publicada en diciembre de 2026.

**Proceso trimestral de actualización.**

1. Correr `ajuste_inpc.R` con el INPC mensual más reciente y pegar la columna `CPI` en `data.csv`.
2. Agregar el trimestre nuevo de las demás series, incluidas `GDP_RW_POT` e `I`.
3. Correr `a02_makedata` → `a03_kalmanfilter` → `a05_forecast` (con el A3 del trimestre en curso) → `a07_adverso`.
4. Correr `a08_cuadro_cnbv.py` para regenerar el cuadro.

---

## Calibración

Cada parámetro se fija con una referencia de literatura para México o de la calibración canónica del FMI, o con datos de la muestra; ningún valor se ajusta para reproducir el pronóstico de Banxico.

### Parámetros de comportamiento (calibración L1)

| Parámetro | Significado | Original | L1 | Respaldo |
| --- | --- | ---: | ---: | --- |
| $b_1$ | Persistencia de la brecha | 0.7322 | 0.7322 | AAMS21 (0.37 rezago + 0.32 adelanto); FMI26 0.7 |
| $b_2$ | Efecto de condiciones monetarias | 0.3 | 0.2 | FMI26 0.2; efecto de largo plazo de la tasa 0.48 vs 0.39 en AAMS21 |
| $b_3$ | Efecto de la brecha de EE. UU. | 0.5 | 0.3 | FMI26 0.3; efecto de largo plazo 1.11 vs 1.13 en AAMS21 |
| $b_4$ | Peso de la tasa real en el MCI | 0.65 | 0.65 | FMI26 0.7 |
| $a_1$ | Persistencia de la inflación | 0.7614 | 0.33 | SRF08 0.33; BIS22 0.30; FMI26 0.5 |
| $a_2$ | Pendiente de la curva de Phillips | 0.2975 | 0.2975 | BIS22 ≈ 0.12 anualizado, comparable con $a_2 a_3$ |
| $a_3$ | Peso de costos internos ($1-a_3$ = traspaso) | 0.5 | 0.65 | FMI26 0.65; traspaso bajo desde 2001 (Capistrán, Ibarra y Ramos-Francia 2012; Cortés 2013) |
| $a_4$ | Peso de la inflación futura en expectativas | — | 1 | Sin valor publicado para México (ver decisiones) |
| $g_1$ | Suavizamiento de la tasa | 0.8 | 0.7 | CM09 0.70; BIS22 0.67 |
| $g_2$ | Respuesta a la inflación esperada | 0.8 | 1.5 | CM09 1.50; principio de Taylor |
| $g_3$ | Respuesta a la brecha | 0.2 | 0.34 | BIS22 0.34 (2003–2018); CM09 0.10 |
| $e_1$ | Peso adaptativo en la UIP | 0.4 | 0.4 | Entre FMI26 (0.2) y AAMS21 (≈ 0.49) |

Con la calibración original la inflación colapsaba a 0.7% en el pronóstico; con L1 converge a 2.9–3.0%. Las persistencias $\rho$ de tendencias y del bloque de EE. UU. conservan los valores de plantilla (0.5 para la meta, 0.8 para el resto).

Referencias: BIS22 = Aguilar, Cantú y Ramírez (2022), BIS WP 1012; AAMS21 = André, Armijo, Medina y Sandoval (2021), Banxico / LAJCB 2023; SRF08 = Sidaoui y Ramos-Francia (2008); CM09 = Castillo y Montoro (2009); FMI26 = FMI, Technical Notes and Manuals 2026/03, basado en Berg, Karam y Laxton (2006), IMF WP/06/81.

### Estados estacionarios

| Parámetro | Original | Final | Respaldo |
| --- | ---: | ---: | --- |
| Crecimiento potencial `ss_DLA_GDP_BAR` | 1.79 | 1.79 | Potencial filtrado 2003–2026: 1.54; FMI mediano plazo 2.1. Prueba con 2.0: la historia no cambia y solo se mueve el final de la muestra (brecha 2026T3 1.59 → 1.25); se mantiene 1.79 |
| Meta de inflación | 3 | 3 | Banxico |
| Tasa real neutral MX `ss_RR_BAR` | 2.6 | 2.6 | Banxico, rango 1.8–3.6 (Informe Trimestral abr–jun 2024) |
| Tendencia del tipo de cambio real `ss_DLA_Z_BAR` | −0.42 | 0 | La plantilla supone apreciación tipo Balassa-Samuelson, que no aplica a México; paridad de poder de compra de largo plazo; dato 2003–2026 +0.28, no distinto de 0 |
| Inflación de EE. UU. | 2 | 2 | Meta de la Fed |
| Tasa real neutral EE. UU. `ss_RR_RW_BAR` | 0.39 | 1.2 | FOMC, SEP sep-2026: 3.2 nominal de largo plazo − 2.0; Laubach-Williams / Holston-Laubach-Williams ≈ 1.0; Fed de San Francisco ≈ 1.5 |

Con estos valores, el premio por riesgo de largo plazo implícito es

```math
\overline{prem} = \bar{r} - \bar{r}^{RW} - \Delta\bar{z} = 2.6 - 1.2 - 0 = 1.4
```

y la Fed converge a 3.2% en lugar de 2.5%. Salvedad: el modelo usa el CPI de EE. UU. y la meta de la Fed es sobre el PCE (el CPI suele correr unas décimas arriba).

### Varianzas de los choques

Las desviaciones estándar de los choques de comportamiento se igualan a la de los choques filtrados (excluyendo 2020T1–2021T2); las de tendencias son una decisión de suavizamiento y conservan la plantilla.

| Choque | Original | Final | Razón observada / supuesta |
| --- | ---: | ---: | --- |
| Demanda | 1.45 | 1.2 | 0.95 |
| Costos (inflación) | 0.93 | 1.5 | 1.08 |
| Tipo de cambio (UIP) | 3 | 3 | 1.02 |
| Política monetaria | 1 | 0.65 | 0.82 (no se itera: la varianza filtrada baja con la supuesta y converge a 0) |

COVID: la varianza del choque de demanda se multiplica por 10 en 2020T2–T4 (opción `'vary'` del filtro). Sin esto, el filtro bajaba el potencial antes de la pandemia; con ello, el sesgo del choque de demanda deja de ser significativo (t de 2.2 a 1.4) y la brecha de 2019T4 pasa de 0.90 a 0.13.

### Diagnóstico de choques

Los choques de tendencia tienen autocorrelación de 0.90–0.99, así que su t ordinario exagera la significancia. Se ajusta con el tamaño de muestra efectivo:

```math
n_{ef} = n\,\frac{1-\rho}{1+\rho}
```

Con este ajuste, los estados estacionarios se deciden con la literatura y con el promedio de la tendencia filtrada, no con el t. Sesgos que permanecen y se documentan: UIP (media 1.2, t ajustado 2.2; ver premio por riesgo) y costos (t ajustado 1.6–1.8).

---

## Decisiones documentadas

Cinco temas se evaluaron con alternativas y se decidió documentarlos sin forzar el modelo; cada uno explica un resultado que un revisor puede cuestionar.

### Brecha del producto positiva frente a la lectura negativa de Banxico

El modelo estima una brecha de +1.6% en 2026T3 (promedio 2023–2026: +1.5%), mientras que Banxico la ve negativa. El QPM solo observa PIB, inflación, tasa y tipo de cambio: con inflación arriba de la meta y un peso fuerte (brecha real del tipo de cambio ≈ −8%), la única forma de explicar esa inflación es exceso de demanda. La brecha subió con cada corrección de supuestos (1.03 → 1.16 → 1.27 → 1.53 en promedio 2023–2026) sin cambiar la historia de 2008, 2009 o 2019.

Consecuencia: el pronóstico base crece menos que el potencial en 2027–2028 mientras la brecha se cierra, porque

```math
\Delta y_t = \Delta\bar{y}_t + \Delta\hat{y}_t
```

Con una brecha negativa el perfil se invertiría. Alternativa evaluada y no adoptada: una ley de Okun con la desocupación de la ENOE, de poca ciclicidad por la informalidad.

### Escenario base frente al consenso

El PIB base de 2027 (1.69%) queda abajo del consenso: Banxico 2.0% (Informe Trimestral jul–sep 2026) y 1.96% en la encuesta de especialistas de noviembre. En 2026 coinciden (1.93% contra 1.9%). La causa es la brecha positiva. Se decidió no anclar la base al consenso con un ajuste de juicio (por ejemplo, un impulso a la inversión por el T-MEC) y presentar la base pura del modelo con esta diferencia explicada.

### Premio por riesgo

El premio es un residuo de la paridad de largo plazo, sin choque ni dato observado. Por eso el choque cambiario tiene media positiva (1.2, t ajustado 2.2), concentrada en episodios de riesgo: 2008–09 (2.65), 2016–19 (3.52) y 2020–21 (3.16); en periodos de calma es cercano a cero (2010–15: −0.23). Alternativa evaluada y no adoptada: premio AR(1) con estado estacionario de 1.4, tasa neutral por identidad y CDS como observable con error de medida.

### Anclaje de expectativas ($a_4$)

La estructura de expectativas con anclaje a la meta está implementada y verificada, pero $a_4$ se mantiene en 1 (expectativas iguales al pronóstico del modelo) porque no hay un valor publicado para México. Puede estimarse con la Encuesta de Expectativas de Banxico a 12 meses.

### Persistencia del choque de política monetaria

El choque de política tiene autocorrelación de 0.53 pero no tiene sesgo (t ajustado −0.6). La persistencia se concentra en episodios en que Banxico se desvió deliberadamente de una regla simple: 2016–18 por debajo (−0.23) y 2022–23 por arriba (+0.25). No se agregó la tasa de la Fed a la regla porque su correlación con el choque es de 0.08, y no se subió el suavizamiento $g_1$ para no calibrar hacia el resultado.

---

## Escenarios

Los dos escenarios parten del mismo trimestre condicionado con datos (2026T4); el adverso suma al base choques sorpresa desde 2027T1, cada uno tomado de un episodio observado de la muestra.

### Condicionamiento de corto plazo (A3), 2026T4

Se fija el trimestre en curso con promedios trimestrales observados (el nivel actual se supone hasta el 31 de diciembre), y cada variable fijada libera el choque de su propia ecuación.

| Variable | Valor 2026T4 | Choque implícito |
| --- | ---: | --- |
| Tipo de cambio FIX, MXN/USD | 18.77 | UIP 3.43 (1.1σ) |
| Tasa objetivo Banxico, % | 6.25 | Política −0.44 (0.7σ) |
| Fondos federales efectiva, % | 3.88 | Fed 0.15 |
| INPC, % t/t anualizada | 4.4 | Costos 1.08 (0.7σ) |

Ningún choque supera 2σ: los datos son coherentes con el modelo.

### Escenario base: estabilidad y crecimiento

El base es el pronóstico del modelo sin juicio adicional, con el bloque de EE. UU. proyectado con sus ecuaciones AR. Coincide con la narrativa de la CNBV en inflación a la baja (2.9% en 2028), política monetaria ordenada (Banxico de 6.25% a 5.7%) y tipo de cambio estable (18.7–19.2). El impulso a la inversión por el T-MEC no está en el modelo y no se agregó como ajuste.

### Escenario adverso: deterioro del entorno

Como el modelo es lineal, el adverso se construye sumando al base el efecto de los choques, que se calcula simulando solo los choques en desviaciones (`a07_adverso.m`):

```math
x^{adv}_t = x^{base}_t + \sum_{k} \frac{\partial x_t}{\partial \varepsilon_k}\,\varepsilon^{adv}_k
```

Los choques son sorpresas y Banxico y la Fed responden con sus reglas, sin trayectoria impuesta.

| Riesgo | Choque | Valores desde 2027T1 | Episodio de calibración |
| --- | --- | --- | --- |
| Incertidumbre por la renovación del T-MEC: depreciación | Tipo de cambio (UIP) | 5.11, 7.81, 7.28, −0.39 | 2016T3–2017T2 |
| Traspaso de la depreciación | Costos | −1.85, −2.60, 0.72, −0.50 | 2016T3–2017T2 |
| Incertidumbre comercial: inversión postergada | Demanda | −1.25, 0.06, −0.45, −0.54 | 2024T4–2025T3 |
| Corrección de la burbuja de IA: recesión moderada en EE. UU. | Brecha de EE. UU. | −0.44, −1.36, −1.07, −0.72 | 50% de 2008T3–2009T2 |
| Escalada geopolítica: inflación en EE. UU. | Inflación de EE. UU. | 1.58, 0.70, 0.96 | 50% de 2021T4–2022T2 |
| Fed restrictiva | Endógena | — | Regla de la Fed |
| Política monetaria restrictiva | Endógena | — | Regla de Taylor |

Cómo se llegó a esta severidad:

- **v1** sumaba la depreciación de 2016–17 sin sus choques de costos y los costos de 2008: inflación de 10.3%, por encima de 2017 (6.8%) y 2022 (8.7%). Se descartó por poco plausible.
- **v2** replica el episodio 2016–17 completo, incluidos sus costos negativos (el modelo sobrestima el traspaso y esos choques lo corrigen), y lleva la inflación de EE. UU. al 50%: inflación máxima de 6.4%.
- **v3 (final)** cambia la demanda a la de 2024T4–2025T3. En el QPM una depreciación real es expansiva por competitividad, y la demanda de 2016–17 (cuando el TLCAN no se rompió) casi no caía, así que el PIB adverso de 2027 quedaba arriba del base. Con la demanda del episodio de aranceles el adverso queda abajo en ambos años.

Resultado final: inflación máxima 6.4% (2028T1), tipo de cambio máximo 22.7 (2027T3), Banxico hasta 9.25%, Fed hasta 4.5% y PIB mínimo de −0.2% a/a (2028T3). En 2027T2–T3 el PIB a/a adverso todavía iguala o supera al base por el canal cambiario, pero el promedio anual queda abajo.

**Tensión con la narrativa:** la CNBV menciona una reducción del margen entre tasas objetivo. En el escenario el diferencial Banxico–Fed se amplía (de 2.4 pp en 2026T4 a 4.9 pp en 2027T4) porque Banxico responde a más inflación que la Fed. Se interpreta el menor margen como detonante de la depreciación inicial, no como resultado; forzarlo requeriría un Banxico menos restrictivo, lo que contradice la propia narrativa.

---

## Modelos satélite y traducción a las variables CNBV

Tres variables del cuadro no salen del QPM: la inversión fija bruta y el CDS 1Y se pronostican con ecuaciones satélite estimadas que toman las trayectorias de cada escenario, y la TIIE de Fondeo y la SOFR se traducen desde las tasas del modelo con su diferencial reciente.

### Inversión fija bruta

Estimada por MCO con errores robustos (HAC), 2003T2–2026T3 sin 2020T1–2021T3 (n = 87), con regresores del filtro de Kalman:

```math
\Delta I_t = \underset{(0.83)}{-0.20} + \underset{(0.000)}{1.49}\,\Delta y_t \;-\; \underset{(0.046)}{0.083}\,\Delta z_t
```

(valores p entre paréntesis; $\Delta$ = variación trimestral anualizada). R² de 0.49, residuos sin autocorrelación (0.12). Se descartaron el rezago de la inversión (p 0.39) y la tasa real, que sale con signo positivo y no significativa en todas las versiones (contemporánea, rezagada 2–4 trimestres, promedio móvil); probablemente por causalidad inversa. El canal de tasa opera a través del PIB del QPM. El cuadro reporta la variación anual y el nivel (millones de pesos de 2018, a tasa anual como los publica INEGI).

### CDS 1Y

Serie del CDS soberano de México a un año (Bloomberg `CMEX1U1 CBIN`, `PX_LAST`), en promedio trimestral. Es estacionaria: ADF, Phillips-Perron y KPSS coinciden en niveles y logaritmos (ADF p ≤ 0.017; PP p ≤ 0.019; KPSS no rechaza), así que no se diferencia. Reemplaza a un ARIMA(1,1,2) previo que diferenciaba la serie y usaba como adverso el límite superior de su banda de 68%.

```math
\ln CDS_t = \underset{(0.000)}{0.712} + \underset{(0.000)}{0.718}\,\ln CDS_{t-1} + \underset{(0.000)}{0.0128}\,\Delta s_t - \underset{(0.063)}{0.035}\,\hat{y}^{RW}_t + \underset{(0.001)}{0.065}\,\pi^{4}_t
```

MCO-HAC, 2003T2–2026T3 sin 2020T2–T3 (n = 92); R² 0.84; robusto sin 2008T4–2009T2. Los coeficientes miden co-movimiento condicional con el peso, la recesión de EE. UU. y la inflación, no causalidad. El nivel de largo plazo, con $\Delta s = 1$, $\hat{y}^{RW} = 0$ y $\pi^{4} = 3$, es

```math
\overline{CDS} = \exp\!\left(\frac{0.712 + 0.0128 \cdot 1 + 0.065 \cdot 3}{1 - 0.718}\right) \approx 26 \text{ pb}
```

2026T4 se fija en el último dato observado (octubre, 36.4 pb). Base: de 36 a 26 pb. Adverso: máximo de 71 pb en 2027T3, entre 2016–17 (56) y 2020 (81); baja a 37–40 en 2028 porque sigue al peso, aunque la economía siga en recesión.

### TIIE de Fondeo y SOFR

| Variable CNBV | Fórmula | Diferencial (promedio 2023T1–2026T3) |
| --- | --- | --- |
| TIIE de Fondeo 1 día | Tasa objetivo del QPM + diferencial | +0.016 pp (desv. est. 0.019) |
| SOFR | Fondos federales efectiva del QPM + diferencial | +0.004 pp (desv. est. 0.031) |

Se usa solo el periodo reciente porque el diferencial SOFR–EFFR depende de la liquidez del mercado de reportos y cambió de signo desde 2018. Fuentes diarias: Banxico (serie SF331451) y Fed de Nueva York.

El PIB y la inflación se reportan como variación anual simple, y el tipo de cambio como promedio trimestral. Todo el cuadro se genera con `a08_cuadro_cnbv.py` y cada fila lleva su fuente en un comentario.

---

## Limitaciones, pendientes y extensiones

La limitación principal es la brecha del producto positiva, que determina el perfil de crecimiento de 2027–2028; el único pendiente antes de entregar es la actualización tras el FOMC.

### Limitaciones

- **Brecha del producto:** sin información del mercado laboral, el signo de la brecha depende del mecanismo inflación–tipo de cambio (ver decisiones).
- **Canal cambiario expansivo:** en la IS una depreciación real estimula la demanda; el efecto contractivo de la incertidumbre se captura solo mediante el choque de demanda del adverso.
- **Premio por riesgo sin dato:** el modelo no tiene choque propio de riesgo país; los episodios de riesgo aparecen como choques cambiarios.
- **Persistencias de plantilla:** los parámetros $\rho$ de tendencias y del bloque de EE. UU. no tienen referencia propia.
- **CPI frente a PCE:** el bloque de EE. UU. usa el CPI, mientras que la meta de la Fed es sobre el PCE.
- **CDS adverso:** regresa a 37–40 pb en 2028 aunque el PIB siga en recesión, porque en la historia el CDS siguió al peso y a la inflación.
- **Corte del PIB:** los resultados usan la serie anterior a la revisión de INEGI de diciembre de 2026.

### Pendientes

| Prioridad | Tarea | Detalle |
| --- | --- | --- |
| Antes de entregar | Actualizar tras el FOMC del 8–9 de diciembre de 2026 | Revisar la tasa efectiva de diciembre en el A3 y correr la sensibilidad con el bloque de EE. UU. exogenizado (`usar_escenario_externo = true`) |
| Antes de entregar | Corregir la etiqueta "Variable 6" de la inversión en la plantilla | Debe ser "Variable 7" |
| Recomendable | Validar la transmisión monetaria | El mínimo de la inflación ante un choque de tasa llega en el trimestre 2; falta una referencia para México |
| Recomendable | Persistencias $\rho$ | Buscar referencias o documentarlas como de plantilla |
| Recomendable | Funciones impulso-respuesta finales | Comparar contra las de la versión original |
| Recomendable | Valor de $a_4$ | Estimarlo con la Encuesta de Expectativas de Banxico |
| Cosmético | Reportes | Descomposición de política con `D4L_CPI{+4}`, rangos de tablas, etiquetas ("Ouptut"), `isLegacy` en `in_sample_report` |
| Opcional | Evaluación fuera de muestra | Pronóstico en pseudo tiempo real con RMSE |

### Extensiones

- **IS desagregada (consumo, inversión, exportaciones e importaciones):** partir del modelo corregido y agregar un término de discrepancia (inventarios y discrepancia estadística) con su propio choque, porque el PIB observado y la suma ponderada de los componentes no coinciden.
- **Réplica en código abierto:** Dynare/Octave o Python, para no depender de MATLAB.

---

## Anexo: flujo de scripts y bitácora

Todo el proceso corre en orden desde los datos hasta el cuadro: R para el INPC, MATLAB con IRIS para el modelo y los escenarios, y Python para los satélites y el Excel.

```mermaid
flowchart LR
    A["ajuste_inpc.R<br/>INPC desestacionalizado"] --> B["data.csv<br/>series trimestrales"]
    B --> C["a02_makedata<br/>logs, tasas y brechas"]
    C --> D["a03_kalmanfilter<br/>brechas y tendencias"]
    D -- "historia filtrada (kalm_his)" --> E["a05_forecast<br/>base + A3 (2026T4)"]
    E --> F["a07_adverso<br/>base + choques 2027"]
    F --> G["a08_cuadro_cnbv.py<br/>satélites y traducción"]
    G --> H[["Cuadro CNBV<br/>8 variables, 2 escenarios"]]
    R["readmodel.m + model.model<br/>ecuaciones, parámetros y varianzas"] --> D
    R --> E
    R --> F
    S["cds_satelite.py<br/>+ TIIE, SOFR y CDS diarios"] --> G
```

`a01_modelproperties` produce las funciones impulso-respuesta y no forma parte del flujo de pronóstico. Antes de correr MATLAB se ejecuta `start.m`, que carga IRIS.

### Bitácora de cambios

| Paso | Cambio | Respaldo |
| --- | --- | --- |
| Datos | Rutas relativas; reportes con `x.isLegacy = true` | No hay licencia de Report Generator |
| Datos | INPC desestacionalizado en R con la especificación de Banxico | 2026T3: 1.6% contra 1.5% de Banxico |
| Datos | Tasa real con inflación esperada `D4L_CPI{+1}` (México y EE. UU.) | Consistencia con la ecuación de Fisher |
| Datos | Brecha de EE. UU. de la CBO en lugar de HP con juicio | Fuente oficial |
| Calibración L1 | $b_2, b_3, a_1, a_3, g_1, g_2, g_3$ con referencias | La inflación converge a 2.9–3.0% |
| Calibración | Estructura de anclaje de expectativas ($a_4 = 1$) | Valor pendiente de respaldo |
| Varianzas | Costos 1.5; demanda 1.2; política 0.65; COVID ×10 en 2020T2–T4 | Razones observada/supuesta 0.82–1.08 |
| Estados estacionarios | Tipo de cambio real −0.42 → 0; r* de EE. UU. 0.39 → 1.2; potencial 1.79 se mantiene | PPP; FOMC y Laubach-Williams; datos de la muestra |
| Decisiones | Premio por riesgo, $a_4$, choque de política, brecha y base contra consenso documentados | Ver decisiones documentadas |
| Escenarios | A3 de 2026T4 con tipo de cambio, tasas e inflación observados | Choques implícitos < 2σ |
| Escenarios | Adverso v1 → v2 → v3; narrativa: burbuja de IA, escalada geopolítica, renovación del T-MEC | Severidad acotada por episodios de la muestra |
| Satélites | Inversión fija bruta (acelerador + tipo de cambio real) | MCO-HAC, n = 87 |
| Satélites | CDS 1Y en niveles con variables macro, en lugar del ARIMA(1,1,2) | Serie estacionaria; MCO-HAC, n = 92 |
| Cuadro | Traducción a TIIE de Fondeo y SOFR; inversión también en niveles | Diferenciales 2023–2026 |
| Datos | Se conservan los resultados con la serie del PIB previa a la revisión de INEGI | Decisión del usuario |
