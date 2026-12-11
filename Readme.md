# Evolución de los medios de pago en el consumo de los peruanos (2015, 2020 y 2025)

Proyecto final del curso **Datos: Diseño, Análisis y Data Storytelling (1AEG0062)** de la Facultad de Economía de la UPC, semestre 2026-20.

Alumna: Vanessa Alor Cabrera


## Fuente de información

Usé la **Encuesta Nacional de Hogares (ENAHO)** del INEI, que se puede descargar desde el portal de microdatos del INEI.

- **Módulo:** 500, Empleo e Ingresos. Es un módulo a nivel de persona, es decir, cada fila de la base es un miembro del hogar.
- **Sección:** Inclusión financiera, que solo responden las personas de 18 años a más.
- **Años:** 2015, 2020 y 2025. En el portal del INEI corresponden a los códigos de encuesta 498, 737 y 1031.


## La pregunta que se usó

Todo el análisis se basa en la **pregunta 558H** del cuestionario. En la cédula de 2025 dice así:

> "En los últimos 12 meses, de … a …, los medios o canales de pago que usted generalmente ha utilizado para realizar sus compras en:"

La pregunta se responde por cada tipo de compra (alimentos, servicios, ropa, etc.) y la persona puede marcar más de un medio de pago. En la base de datos aparece como las variables `p558h`, con la forma `p558h[tipo de compra]_[medio de pago]`. Por ejemplo, `p558h4_1` indica si la persona pagó en efectivo los servicios de la vivienda.

### Medios de pago y sus códigos

Los códigos del efectivo, el débito, el crédito y el "no compra" se mantienen en los tres años. Lo que cambia es la opción digital:

| Medio de pago | 2015 | 2020 | 2025 |
|---|---|---|---|
| Dinero en efectivo | 1 | 1 | 1 |
| Tarjeta de débito | 2 | 2 | 2 |
| Tarjeta de crédito | 3 | 3 | 3 |
| Canal digital | 4 (banca por internet) | 4 (pago por internet o celular) | 8 (otros canales digitales: banca móvil, banca por internet, cajeros) |
| Billetera digital (Yape, Plin, etc.) | no existe | no existe | 7 |
| No compra | 6 | 6 | 6 |

La opción de billetera digital recién se incorporó en la ENAHO a partir de 2024. Por eso solo la pude incluir para 2025, como un indicador extra. Si se hubiera preguntado desde antes, habría sido interesante ver cómo fue creciendo su uso.

### Tipos de compra y cómo los agrupé

La pregunta tiene nueve tipos de compra (más tres filas de "otro"). Usé ocho y los agrupé en tres grupos:

| Grupo | Tipos de compra de la pregunta 558H |
|---|---|
| Canasta básica | 1. Alimentos de pan llevar · 3. Productos de lavandería y aseo del hogar · 5. Combustible para cocinar · 6. Productos de aseo personal |
| Servicios | 4. Servicios de la vivienda: luz, agua, teléfono, internet, celular |
| Bienes durables | 7. Prendas de vestir y calzado · 8. Muebles y enseres · 9. Artefactos electrodomésticos |

Dejé fuera el tipo 2 (alimentos preparados) para que los grupos quedaran más claros. Además de los tres grupos, calculé un **total** con los ocho tipos de compra juntos.

### Otras variables

| Variable | Para qué la usé |
|---|---|
| `conglome`, `vivienda`, `hogar`, `codperso` | Identificar a cada persona |
| `p208a` | Edad, para quedarme solo con las personas de 18 años a más |
| `ubigeo` | Los dos primeros dígitos dan el departamento |
| `fac500a` | Factor de expansión del módulo 500, para que los resultados representen a toda la población |

## Indicadores

Los cuatro indicadores clave son el porcentaje de adultos que paga con cada medio en al menos una de sus compras:

1. **Efectivo**
2. **Tarjeta de débito**
3. **Tarjeta de crédito**
4. **Canales digitales** (internet o celular)

Más un indicador extra para 2025:

5. **Billetera digital** (Yape, Plin, etc.)

Cada indicador se calcula para el total de compras y para cada grupo: canasta básica, servicios y bienes durables.

## Cómo se construyeron

1. **Descarga y lectura.** El script descarga el módulo 500 de cada año y lee solo las columnas necesarias.
2. **Población.** Me quedo con las personas de 18 años a más que respondieron la sección de inclusión financiera.
3. **Variables 1 y 0.** Para cada medio de pago y cada grupo de compra creo una variable que vale 1 si la persona usó ese medio en al menos una compra del grupo, y 0 si compró pero con otro medio.
4. **"No compra".** Si la persona no compró nada de ese grupo, el indicador queda vacío para no bajar el porcentaje de forma artificial.
5. **Loop por año.** Como los códigos de efectivo, débito y crédito son iguales en los tres años, ese proceso lo hago con un loop. Solo cambia el código digital (4 o 8).
6. **Billetera digital.** Se trabaja aparte, solo para 2025, con el código 7.
7. **Pool.** Junto los tres años en una sola base, una debajo de otra, con una variable de año.
8. **Promedios ponderados.** Calculo el promedio de cada indicador ponderado con `fac500a`, por año y tipo de compra a nivel nacional, y por año, departamento y tipo de compra a nivel departamental.
9. **Exportación.** Guardo los resultados en dos archivos de Excel que alimentan el tablero.

La muestra de adultos fue de 78 580 personas en 2015, 41 013 en 2020 y 76 207 en 2025.

## Tablero en Power BI

El tablero tiene una página por indicador y una página de resumen. Todas tienen filtros por departamento y tipo de compra, y en cada gráfico se compara el promedio del departamento elegido con el promedio nacional. Las páginas de cada indicador incluyen además un mapa del Perú por departamento, para el cual usé un archivo TopoJSON de los departamentos del país.

## Limitaciones

- La opción digital no es exactamente la misma en los tres años, porque la ENAHO fue cambiando la pregunta. Usé el código más parecido en cada año.
- La billetera digital solo se puede ver en 2025, así que no hay forma de ver su evolución dentro de este periodo.
- A nivel departamental algunas muestras son pequeñas, y en algunos casos el indicador sale 0% porque nadie de la muestra reportó ese medio de pago.
- La muestra de 2020 es más pequeña que la de los otros años.


## Para replicarlo

1. Abrir `TF_medios_de_pago_2015_2020_2025.R` y cambiar la ruta de `path_clase` por la carpeta donde se quiera trabajar.
2. Correr el script completo. La primera vez descarga las bases del INEI, así que puede demorar un poco.
3. Antes de abrir el tablero, abrir los Excel de la carpeta `Trabajado` y guardarlos una vez desde Excel. Así Power BI los lee sin problemas.
4. Abrir el archivo de Power BI y, si es necesario, actualizar la ruta del Excel en **Transformar datos → Configuración de origen de datos**.

