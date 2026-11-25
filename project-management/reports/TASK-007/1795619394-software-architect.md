<!-- capturado por capture-report.sh · 2026-11-25 10:09:54 · evento=PostToolUse · agent_id=a917c3508b6007366 -->
# TASK-007: normativa ecuatoriana de licencias, pesos y documentación de vehículos (P7 y P62)

Hay tres cambios grandes:
- **Peso que decide la licencia:** el Reglamento no usa el peso bruto vehicular (PBV) para separar la licencia C de la E. Usa la **capacidad de carga**: C hasta 3,5 t, E desde 3,6 t.
- **Documento obligatorio que falta:** cada unidad de 3,5 t o más de PBV, remolcadas incluidas, necesita el **Certificado de Operación Regular (COR)** del ministerio de transporte (antes MTOP). Dura 2 años. El catálogo de documentos no lo tiene; solo tiene el certificado especial, que es de un solo viaje.
- **Revisión técnica de remolcadas:** la norma nacional confirma que semirremolques y remolques pasan su propia revisión técnica cada año, con adhesivo propio.

No modifiqué ningún archivo del repositorio. Los textos oficiales los descargué en el scratchpad para leerlos. Fecha de consulta de todas las fuentes: 2026-11-25.

## 1. Categorías de licencia (P7)

**Norma vigente:** Reglamento General de la Ley de Tránsito (Decreto 1196), art. 132, sustituido por el Decreto 975 (Registro Oficial Suplemento 741, 2016-04-26). Lo leí en el texto consolidado de Lexis, con última modificación del 2017-09-13. No pude comprobar si hubo reformas al art. 132 después de 2017 (**A VERIFICAR**). Las fichas de la ANT actualizadas el 2026-01-13 coinciden con este texto.

**No profesionales**
- **A:** ciclomotores, motocicletas, tricar y cuadrones.
- **B:** automóviles y camionetas con acoplados de hasta 1,75 t de carga útil, o casas rodantes.
- **F:** vehículos adaptados para personas con discapacidad.

**Profesionales**
- **A1:** vehículos de menos de 4 ruedas de transporte público o comercial (mototaxis, tricimotos) y los del tipo A.
- **C1:** vehículos policiales, ambulancias y de emergencia.
- **C:**
  - 3.1: vehículos comerciales o del Estado de hasta 26 asientos, y los del tipo B.
  - 3.2: vehículos de 4 ruedas o más "con una capacidad de carga de hasta 3,5 Toneladas".
- **D:** transporte público o del Estado de más de 26 asientos.
- **E:** vehículos comerciales o del Estado "con una capacidad de carga desde 3.6 toneladas". Incluye vehículos de uso especial, mercancías o sustancias peligrosas y vehículos férreos.
- **G:** maquinaria agrícola, maquinaria pesada y equipos camineros (tractores, motoniveladoras, retroexcavadoras, montacargas, palas mecánicas).

Equivalencias que dice el texto: "Las licencias comprendidas en la categoría profesional habilitan también conducir los vehículos especificados en el tipo B". El tipo C también incluye expresamente al B.

**D1 y E1 no aparecen** en el art. 132 vigente ni en las fichas de la ANT, que listan A1, C, C1, D, E y G. No encontré la norma que las retiró (**A VERIFICAR**).

**Ficha oficial de la ANT (redacción distinta a la del Reglamento):**
- Tipo E: "Camiones pesados y extra pesados con o sin remolque de más de 3,5 toneladas, tráiler, volquetas, tanqueros, plataformas públicas, cuenta propia, otros camiones…".
- Tipo C: "camionetas livianas o mixta hasta 3.500 kg, hasta 8 pasajeros".

**¿Interviene el peso y los límites son inclusivos?**
- Sí interviene, pero es la **capacidad de carga** (carga útil), no el PBV.
- C "hasta 3,5 t" es inclusivo. E "desde 3,6 t" es inclusivo.
- Entre 3,5 y 3,6 t hay un hueco que el texto no resuelve.
- La ficha de la ANT dice "más de 3,5 t" (exclusivo) sin precisar la magnitud.
- Hay que confirmar con la ANT qué peso exige (**A VERIFICAR**).

**Por tipo de vehículo:**
- **Camión rígido:** C si su capacidad de carga es de 3,5 t o menos; E si es de 3,6 t o más.
- **Tractocamión/tráiler y volqueta:** E, según la ficha de la ANT.
- **Semirremolque y remolque:** no se conducen solos. La categoría la decide el cabezal; E porque la norma dice "con o sin remolque".
- **Maquinaria:** G.
- **Moto:** A, o A1 si es comercial.
- **Camioneta:** B o C. Para camionetas de una empresa que transporta su propia carga ("cuenta propia"), no está claro cuál de las dos exige la ANT (**A VERIFICAR**).

**Que E habilite para los vehículos de C no está escrito en la norma.** Es una creencia habitual, no texto vigente (**A VERIFICAR** con la ANT). Hasta confirmarlo, no conviene precargar la tabla de equivalencias "E cubre C".

**Vigencia y puntos:**
- 5 años desde la expedición (Ley de Tránsito, art. 96; Reglamento, art. 129).
- Se puede renovar desde 90 días antes del vencimiento (Reglamento, art. 131).
- 30 puntos para los 5 años (Ley, art. 97, texto de la Ley RO-S 180 de 2014-02-10).
- El art. 98 (texto de 2018) da 2 puntos extra por cada año sin sanción.
- La reforma de 2021 (nota de la Asamblea, 2021-04-30) quitó la pérdida de puntos para las contravenciones de 3.ª a 7.ª clase y descuenta el 50 % de la licencia a quien conserve los 30 puntos 5 años. También anunció exámenes anuales para conductores profesionales. Si los puntos extra pueden superar 30 y si los exámenes anuales quedaron en el texto final: **A VERIFICAR**. Esto afecta a `core_setting.drivers.license_initial_points`, que hoy se usa también como máximo de puntos.

## 2. Transporte por cuenta propia

**Norma vigente:**
- **Qué es:** Ley de Tránsito, art. 58: es el transporte de bienes dentro de las actividades comerciales propias, con flota propia, y "Requerirá de una autorización". Los vehículos deben estar matriculados a nombre de la empresa. Se distingue del transporte "particular", que no requiere título habilitante (Reglamento, art. 57).
- **Vigencia de la autorización:** 10 años, renovable (Reglamento, art. 75).
- **Quién la concede (Reglamento, art. 83):** la ANT, en exclusiva, si es interprovincial. Si es dentro del cantón, la provincia o la región, el gobierno local que haya asumido la competencia; si no la asumió, la ANT.

**Trámite de la ANT, autorización "cuenta propia nacional"** (Resolución 079-DIR-2020-ANT, 2020-12-16):
- Vigencia: 10 años.
- Costo: USD 81 por vehículo.
- Requisitos: RUC con la actividad comercial, matrícula a nombre del solicitante, vehículos homologados y acordes al giro del negocio.

**Habilitación de cada vehículo** (ficha de la ANT, Resolución 018-DIR-2022-ANT reformada por la 021-DIR-2024-ANT):
- Dura lo mismo que la autorización. Costo: USD 115 por vehículo.
- Requisitos: matrícula vigente y revisión técnica vigente. Para vehículos de más de 3,5 t, no deber valores al ministerio de transporte por el COR.

**Póliza de responsabilidad civil: hay contradicción (A VERIFICAR):**
- La Resolución 018-DIR-2022-ANT, art. 14, numeral 5, exige una póliza de 1 año para la habilitación de vehículos. Los numerales 6 y 7 dicen "No aplica para cuenta propia"; el 5 no. La cita viene de una certificación del municipio de Archidona.
- La ficha de la ANT para cuenta propia no menciona la póliza.
- Un resumen de búsqueda de otra ficha de la ANT decía que solo aplica a personas jurídicas. No pude abrir esa página (error 403).

**¿Lo necesita un camión de empresa en Quito?** Sí, si transporta carga propia como parte de su actividad comercial: eso es cuenta propia, no transporte particular. Lo que no pude confirmar es quién la emite si los camiones solo circulan dentro del Distrito Metropolitano: ¿el Municipio o la ANT? (**A VERIFICAR**).

## 3. Revisión técnica vehicular

**Norma vigente:**
- **Reglamento, art. 308** (reformado en 2016): los vehículos particulares, públicos, comerciales y por cuenta propia pasan revisión técnica "una vez al año". Los vehículos nuevos están exentos 3 periodos.
- **Resolución 025-DIR-2019-ANT**, art. 4 (RO-EE 1019 de 2019-07-18; última reforma RO 103-3S de 2022-07-12): "Todos los vehículos a motor y unidades de carga (remolques y semirremolques)" pasan revisión **anual**. Va según el último dígito de la placa y vale hasta el último día de ese mes del año siguiente.
- **Misma resolución, art. 9:** el tractocamión se revisa completo. Del semirremolque o remolque se revisan luces, frenos, aros, neumáticos y estructura. Pueden revisarse juntos o por separado, y cada uno lleva **su propio adhesivo**.
- **Excepciones (art. 76):** las volquetas no están exentas.

**Quito:** la ficha del Municipio (actualizada el 2024-09-02, Código Municipal, Ordenanza 0053-2023) solo dice "Vigencia anual". No distingue carga, livianos ni motos. No encontré ninguna fuente vigente con revisión semestral para carga o cuenta propia en Quito.

## 4. SPPAT

**Norma vigente:**
- La Ley reformatoria (RO-S 407, 2014-12-31) sustituyó los arts. 215 a 229 de la Ley de Tránsito y creó el "Sistema Público para Pago de Accidentes de Tránsito". Lo pagan anualmente "todos los vehículos a motor".
- Su disposición transitoria cuarta mantuvo las pólizas SOAT hasta que vencieran y ordenó cobrar la tasa del SPPAT "en la matriculación vehicular", a través del sistema del SRI.
- El Decreto Ejecutivo 805 (2015-10-22, RO 635 de 2015-11-25) creó el Servicio que lo administra.
- **Sí sustituyó al SOAT.** Es una tasa pública, no un seguro. Desde el punto de vista jurídico, la sustitución es de 2014-12-31 y se aplicó en 2015.
- El Reglamento consolidado de 2017 todavía tiene artículos sobre el SOAT (arts. 332 a 379). Prevalece la ley.

**A VERIFICAR:** como la ley dice "vehículos a motor", los semirremolques y remolques probablemente no pagan SPPAT.

**Quito, práctica actual** (fichas del Municipio actualizadas el 2024-11-07): la matrícula se divide en dos documentos:
- la **especie de matrícula**, que dura 5 años;
- el **documento anual de circulación**, que dura 1 año y exige la revisión técnica aprobada y el pago anual al SRI.

## 5. Tabla Nacional de Pesos y Dimensiones

**Norma vigente:** Acuerdo Ministerial 028-2022 del MTOP (firmado el 2022-06-24, Registro Oficial Segundo Suplemento 103 de 2022-07-12). Deroga el 032-2020.

Dos dudas (**A VERIFICAR**):
- La ficha del certificado (2026-01-06) todavía cita el Acuerdo Ministerial 018-2016.
- La disposición general segunda ordena actualizar la Tabla cada año, así que puede haber una versión posterior.

**Nomenclatura (art. 9):** el primer número es el número de ejes del camión o tractocamión. Letras: D, DA y DB (camión de 2 ejes pequeño, mediano y grande), A (3 ejes), C (4 ejes), O (tándem direccional y posterior), S (semirremolque), R (remolque), B (remolque balanceado), V (volqueta), T (tractocamión).

**Peso bruto máximo, unidades solas:**

| Código | Unidad | PBV máximo (t) |
|---|---|---|
| 2D | Camión de 2 ejes pequeño (5,5 m) | 7 |
| 2DA | Camión de 2 ejes mediano | 10 |
| 2DB | Camión de 2 ejes grande | 18 |
| 3-A | Camión de 3 ejes | 27 |
| 4-C | Camión de 4 ejes | 31 |
| 4-O | Tándem direccional y posterior | 34 |
| V2DB | Volqueta de 2 ejes | 18 |
| V3A | Volqueta de 3 ejes | 27 |
| T2 / T3 | Tractocamión de 2 / 3 ejes | 18 / 27 |
| R2 / R3 | Remolque de 2 / 3 ejes | 14 / 21 |
| S1 / S2 / S3 | Semirremolque de 1 / 2 / 3 ejes | 11 / 20 / 24 |
| B1 / B2 / B3 | Remolque balanceado de 1 / 2 / 3 ejes | 7 / 14 / 21 |

**Combinaciones permitidas (cabezal + remolcado), largo máximo 20,50 m:**

| Código | PBV máximo (t) |
|---|---|
| 2S1 / 2S2 / 2S3 | 29 / 38 / 42 |
| 3S1 / 3S2 / 3S3 | 38 / 47 / 48 (más 3 t de tolerancia en control para 3S3) |
| 2R2 / 2R3 | 32 / 39 |
| 3R2 / 3R3 | 41 / 48 |
| 2B1 / 2B2 / 2B3 | 25 / 32 / 39 |
| 3B1 / 3B2 / 3B3 | 34 / 41 / 48 |

- Hay semirremolques especiales (furgón refrigerado, sider, petrolero, nodriza, cama baja) con "Certificado Excepcional de Operación Regular".
- **Ninguna combinación tiene más de un remolcado.** Interpretación mía para P55: la Tabla no contempla varios remolcados por cabezal (**A VERIFICAR**).
- El texto que extraje del PDF dice "3-A", "4-C" y "4-O". La ficha del COR escribe "3A/V3A" y "4-0". La notación exacta está por confirmar (**A VERIFICAR**).

**Certificados del ministerio de transporte:**
- **COR (Certificado de Operación Regular), art. 11:** lo deben obtener "los propietarios de los vehículos y unidades de carga con PBV igual o superior a 3.5 toneladas" (inclusivo) antes de circular. Dura **2 años**. El art. 14 fija requisitos propios para remolques y semirremolques, así que cada remolcado tiene su COR.
- **COE (Certificado de Operación Especial), arts. 23 a 26:** solo para cargas indivisibles que exceden la Tabla. Vale 8 días y un solo evento. Tipo I: de 48 a 59 t.
- El ministerio ha cambiado de nombre. La prensa da: "Infraestructura y Transporte" por el Decreto 102 de 2025 y "Infraestructura y Tecnología" por el Decreto 426 de 2026. La ficha de gob.ec usa "Infraestructura y Tecnología" (**A VERIFICAR**).

## Qué cambia en los catálogos precargados (propuestas; las aprueba el usuario)

1. **`drivers_license_category`** (`docs/database/tables/11-catalogs.md:139-141`; `docs/PROJECT.md:21`):
   - Cambiar las descripciones de C ("capacidad de carga hasta 3,5 t; hasta 26 asientos; incluye B") y de E ("capacidad de carga desde 3,6 t; con o sin remolque; tráiler, volquetas, tanqueros, cuenta propia; mercancías peligrosas").
   - Añadir B solo si la flota incluye camionetas.
   - No precargar "E cubre C".
2. **`assignments_license_category_rule`** (`07-assignments.md:112-141`):
   - La regla debe decidir con la capacidad de carga (`vehicles_vehicle.load_capacity_kg`, hoy opcional), no con el PBV. Si se adopta, ese campo pasa a ser obligatorio en las unidades motorizadas.
   - Propuesta: camión rígido C hasta 3.500 kg inclusive; camión rígido E desde 3.600 kg (el hueco entre 3,5 y 3,6 t lo decide el usuario o la ANT); tractocamión y volqueta, E.
3. **`vehicles_axle_configuration`** (`11-catalogs.md:80`):
   - Precargar los códigos de la Tabla con su número de ejes, su PBV máximo y la referencia "AM 028-2022, RO 2S 103, 2022-07-12".
   - `UNIT`: códigos de la unidad sola (T3, S2…). `COMBINATION`: códigos del conjunto (3S2…). Así queda resuelta la duda DB-14: la unidad lleva su código y el enganche registra la combinación.
   - Usar códigos sin guion (3A, 4C, 4O) para cumplir el `CHECK` y poner la notación oficial en el nombre.
   - "2D" es un camión pequeño de 7 t: comprobar si los camiones de la empresa son en realidad 2DA o 2DB.
4. **Tipos de documento** (`10-documents.md:33-41`; `docs/PROJECT.md:22-24`):
   - Añadir el **COR**: nivel unidad, vence (2 años), adjunto, obligatorio para los cinco tipos con PBV de 3,5 t o más.
   - `MTOP_OPERATION_CERTIFICATE` (el especial, de un viaje) no es un documento que venza por unidad: retirarlo de la precarga o dejarlo sin vencimiento.
   - Mantener `SEMITRAILER` y `TRAILER` en `AMT_TECHNICAL_REVIEW` (confirmado).
   - Dividir `AMT_REGISTRATION` en documento anual de circulación (1 año) y especie de matrícula (5 años), si el usuario lo quiere.
   - El SPPAT sigue sin ser un documento aparte.
   - En la póliza y la habilitación, recoger la duda sobre la póliza.
5. **`docs/PROJECT.md:39`:** la mención a la "licencia E1" para mercancías peligrosas está desactualizada; hoy las cubre E. Hay que quitar la referencia al ministerio como "MTOP" sin aclarar que cambió de nombre.

## Lo que el usuario debe validar

1. Si la regla de licencia usa la capacidad de carga (como el Reglamento) o el PBV, y cómo se trata el tramo entre 3,5 y 3,6 t.
2. Si una licencia E habilita los vehículos de C (pedir confirmación a la ANT); de momento solo se precarga lo que dice el texto.
3. Si los camiones circulan fuera del Distrito Metropolitano (eso decide si la autorización la da la ANT o el Municipio) y si la ANT les exigió póliza de responsabilidad civil al habilitarlos.
4. La configuración real de cada unidad según la Tabla (2DA/2DB frente a 2D; T3 + S2/S3) y si alguna circula con más de un remolcado.
5. Añadir el COR (2 años) al catalogo y retirar o redefinir el certificado especial.
6. Si se controla la matrícula de Quito como documento anual más especie de 5 años.
7. El tope de puntos (30 o 30 más los extra) y los exámenes anuales de los conductores profesionales.

## Fuentes (todas consultadas el 2026-11-25)
- [Reglamento General de la Ley de Tránsito, texto Lexis (arts. 56-57, 64-68, 74-75, 83, 129-132, 306-309, 332-347)](https://www.metrodequito.gob.ec/wp-content/uploads/15.RLOTTTSV.pdf)
- [Reglamento General de la Ley de Tránsito, ficha en gob.ec](https://www.gob.ec/regulaciones/reglamento-general-aplicacion-ley-organica-transporte-terrestre-transito-seguridad-vial)
- [Ley Orgánica de Transporte Terrestre, Tránsito y Seguridad Vial, texto Lexis con modificaciones hasta 2018-08-21 (arts. 58, 95-98, 102-103, Título del SPPAT, transitoria cuarta)](https://www.quito-turismo.gob.ec/descargas/2019/lotaip2019/agosto/normativa/LEY%20ORGANICA%20TRANSPORTE%20TERRESTRE.pdf)
- [ANT: licencia profesional por primera vez, tipos A1, C, C1, D, E, G (actualizada 2026-01-13)](https://www.gob.ec/ant/tramites/emision-licencia-conducir-primera-vez-profesional-tipo-a1-c-c1-d-g)
- [ANT: licencia no profesional tipo B (actualizada 2026-01-13)](https://www.gob.ec/ant/tramites/emision-licencia-conducir-primera-vez-no-profesional-tipo-b)
- [ANT: renovación de licencia profesional](https://www.gob.ec/ant/tramites/renovacion-licencia-conducir-profesional-tipo-a1-c-c1-d-g)
- [Asamblea Nacional: reforma de 2021 a la Ley de Tránsito](https://www.asambleanacional.gob.ec/es/node/71697)
- [ANT: autorización cuenta propia nacional (079-DIR-2020-ANT)](https://www.gob.ec/ant/tramites/autorizacion-operacion-servicio-transporte-cuenta-propia-nacional)
- [ANT: habilitación vehicular cuenta propia](https://www.gob.ec/ant/tramites/habilitacion-vehicular-transporte-cuenta-propia-personas)
- [ANT: habilitación de un vehículo de una autorización de cuenta propia (error 403; solo resumen de búsqueda)](https://www.gob.ec/ant/tramites/habilitacion-vehiculo-autorizacion-transporte-cuenta-propia)
- [Certificación del municipio de Archidona que cita la Resolución 018-DIR-2022-ANT, art. 14](https://esacc.corteconstitucional.gob.ec/storage/api/v1/10_DWL_FL/e2NhcnBldGE6J2VzY3JpdG8nLCB1dWlkOic5YWIwODc0ZC00MWYzLTQ3NDctYmYyYi00OTdkNTkwNzA4Y2QucGRmJ30=)
- [Resolución 025-DIR-2019-ANT, Reglamento de Revisión Técnica Vehicular (arts. 4, 9, 76)](https://www.gob.ec/sites/default/files/regulations/2024-11/Documento_RESOLUCION-025-DIR-2019-ANT.pdf)
- [Ficha de la resolución 025-DIR-2019-ANT](https://www.gob.ec/regulaciones/resolucion-no-025-dir-2019-ant)
- [Municipio de Quito: revisión técnica vehicular](https://www.gob.ec/gaddmq/tramites/revision-tecnica-vehicular-rtv)
- [Municipio de Quito: documento anual de circulación](https://www.gob.ec/gaddmq/tramites/renovacion-documento-anual-circulacion)
- [Municipio de Quito: especie de matrícula](https://www.gob.ec/gaddmq/tramites/renovacion-especie-matricula-vehicular)
- [Decreto Ejecutivo 805 (SPPAT)](https://www.gob.ec/regulaciones/decreto-ejecutivo-num-805-22-octubre-2015-crea-servicio-publico-pago-accidentes-transito-sppat)
- [SPPAT: devolución de valores cobrados en el sistema del SRI](https://www.gob.ec/sppat/tramites/solicitud-devolucion-valores-valores-indebidos-exceso-tasa-recargos-sppat-sistema-sri)
- [Acuerdo Ministerial 028-2022, Registro Oficial 2S 103 (Tabla y certificados de operación)](https://esacc.corteconstitucional.gob.ec/storage/api/v1/10_DWL_FL/eyJjYXJwZXRhIjoicm8iLCJ1dWlkIjoiZjRjOTIwNWMtNGQzMC00NWU4LWI4OGQtMDliZTc1ZmQyZTcyLnBkZiJ9)
- [Ministerio: Certificado de Operación Regular (actualizada 2026-01-06)](https://www.gob.ec/mit/tramites/emision-certificado-operacion-regular)
- [Ministerio: Certificado de Operación Especial 48-60 t](https://www.gob.ec/mit/tramites/emision-certificado-operacion-especial-vehiculos-48-60-toneladas-0)
- [Tabla anterior publicada por Aduana (solo como contraste)](https://www.aduana.gob.ec/archivos/Boletines/tabla_nacional_de_pesos_y_dimensiones.pdf)
- Cambio de nombre del ministerio (prensa, no oficial): [Primicias, fusión de ministerios](https://www.primicias.ec/politica/fusion-nombre-ministerio-obras-publicas-vivienda-decreto-daniel-noboa-ecuador-103009/) · [Primicias, Infraestructura y Telecomunicaciones](https://www.primicias.ec/politica/fusion-ministerios-infraestructura-telecomunicaciones-daniel-noboa-decreto-125834/)

## INFORME
TASK-ID: TASK-007
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: PENDIENTE (los cambios a `docs/PROJECT.md` y `docs/database/tables/{07-assignments,10-documents,11-catalogs}.md` dependen de que el usuario valide la lista de arriba)
Archivos tocados:
- ninguno (solo descargas temporales en el scratchpad, fuera del repositorio)
Comandos ejecutados:
- `pdftotext -layout` sobre el Reglamento General de la Ley de Tránsito, la Ley de Tránsito, el Acuerdo Ministerial 028-2022 y la Resolución 025-DIR-2019-ANT → PASS
- `curl` a gob.ec (conexión reiniciada; se usó WebFetch en su lugar) → FAIL
Hallazgos:
- [MAJOR] docs/database/tables/07-assignments.md:112 — la regla de licencia usa el PBV (líneas 121-122 y 135-141), pero el Reglamento, art. 132, separa C y E por capacidad de carga (hasta 3,5 t / desde 3,6 t, con hueco entre ambas) → database-engineer (con la decisión del usuario, P7)
- [MAJOR] docs/database/tables/10-documents.md:39 — falta el Certificado de Operación Regular (obligatorio para unidades y remolcadas de 3,5 t o más de PBV, 2 años, AM 028-2022, art. 11); el certificado precargado es el especial, de un solo viaje (art. 24) → database-engineer y requirements-analyst (`docs/PROJECT.md:24`, con aprobación del usuario)
- [MINOR] docs/database/tables/11-catalogs.md:80 — ya se pueden precargar las configuraciones con ejes y PBV de la Tabla vigente; "2D" (7 t) probablemente no corresponde a los camiones de la empresa → database-engineer
- [MINOR] docs/database/tables/11-catalogs.md:139 — las descripciones de C y E no reflejan el art. 132 vigente → database-engineer
- [MINOR] docs/PROJECT.md:39 — la "licencia E1" no existe en el art. 132 vigente; hoy E cubre mercancías peligrosas → requirements-analyst (con aprobación del usuario)
- [MINOR] docs/database/tables/10-documents.md:37 — en Quito la matrícula es especie de 5 años más documento anual de circulación; el SPPAT solo lo pagan los vehículos a motor → database-engineer
- [MINOR] docs/database/tables/11-catalogs.md:172 — el tope de 30 puntos puede no ser correcto si se aplican los 2 puntos extra (Ley, art. 98) → database-engineer (A VERIFICAR)
Pendientes:
- Que el usuario valide los 7 puntos de la lista
- Confirmar con la ANT: el peso que decide la licencia, si E habilita los vehículos de C, la póliza de cuenta propia y quién la emite en Quito
- Confirmar si la Tabla tiene una versión posterior a AM 028-2022 y el nombre actual del ministerio
- technical-lead: abrir ISSUEs para los hallazgos, que son sobre la documentación de TASK-004 y no sobre esta tarea; los dos MAJOR impedirían VERIFIED en TASK-007 si se evalúan aquí
