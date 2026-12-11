#---------------------------------------------------------------------
# Curso: Datos: Diseño, Análisis y data storytelling (1AEG0062)
# Semestre: 2026-20
# Proyecto final: Evolución de los medios de pago sobre el
# consumo de los peruanos (2015, 2020 y 2025)
# Integrante: Vanessa Alor - Código: U202216829
#---------------------------------------------------------------------

library(tidyverse)
library(haven)
library(labelled)
library(sjmisc)
library(openxlsx)

path_clase     <- "C:/Users/VANESSA/Desktop/UPC/X CICLO/Datos, Diseño, Análisis y Storytelling/Trabajo Final"
path_data      <- file.path(path_clase, "Data")
path_trabajado <- file.path(path_clase, "Trabajado")

dir.create(path_data, showWarnings = FALSE)
dir.create(path_trabajado, showWarnings = FALSE)


# 1. Descarga del módulo 500 (Empleo e ingresos) de cada año

# Código de la ENAHO en el portal del INEI: 2015 = 498, 2020 = 737, 2025 = 1031
codigos <- c("2015" = "498", "2020" = "737", "2025" = "1031")
options(timeout = 600)

for (x in names(codigos)) {
  zip_local <- file.path(path_data, paste0(codigos[x], "-Modulo05.zip"))
  if (!file.exists(zip_local)) {
    download.file(paste0("https://proyectos.inei.gob.pe/iinei/srienaho/descarga/STATA/",
                         codigos[x], "-Modulo05.zip"),
                  destfile = zip_local, mode = "wb")
  }
 
  zip::unzip(zip_local, exdir = path_data)
}

list.files(path_data, pattern = "500\\.dta$", recursive = TRUE, ignore.case = TRUE)


# 2. Construcción de los indicadores para cada año

# Pregunta 558H: medio de pago que usa en cada tipo de compra (personas de 18 años a más)
# Códigos iguales en los tres años: _1 efectivo, _2 tarjeta de débito, _3 tarjeta de crédito, _6 no compra
# Canal digital: _4 en 2015 y 2020 (banca por internet / pago por internet o celular)
#                _8 en 2025 (otros canales digitales: banca móvil, banca por internet, cajeros)

cat_basica    <- c(1, 3, 5, 6)  # pan llevar, limpieza del hogar, combustible para cocinar, aseo personal
cat_servicios <- 4              # servicios de la vivienda (luz, agua, teléfono, internet, celular)
cat_durables  <- c(7, 8, 9)     # ropa y calzado, muebles, electrodomésticos
cat_total     <- c(cat_basica, cat_servicios, cat_durables)

anios <- c(2015, 2020, 2025)

for (x in anios) {

  archivo <- list.files(path_data, pattern = paste0("enaho01a-", x, "-500\\.dta$"),
                        recursive = TRUE, full.names = TRUE, ignore.case = TRUE)

  mod500 <- read_dta(archivo[1],
                     col_select = matches("^(conglome|vivienda|hogar|codperso|ubigeo|p208a|fac500a|p558h)"))
  names(mod500) <- tolower(names(mod500))

  cod_digital <- if (x == 2025) 8 else 4

  mod500 <- mod500 %>%
    mutate(
      id_persona = paste0(conglome, vivienda, hogar, codperso),
      year = x,
      edad = as.numeric(p208a),
      across(starts_with("p558h"), as.numeric)
    ) %>%
    filter(edad >= 18, !is.na(p558h1_1))

  # Compró al menos un producto o servicio del grupo (no marcó "No compra")
  mod500 <- mod500 %>%
    mutate(
      compra_total     = rowSums(across(all_of(paste0("p558h", cat_total, "_6")), ~ .x == 0), na.rm = TRUE) >= 1,
      compra_basica    = rowSums(across(all_of(paste0("p558h", cat_basica, "_6")), ~ .x == 0), na.rm = TRUE) >= 1,
      compra_servicios = rowSums(across(all_of(paste0("p558h", cat_servicios, "_6")), ~ .x == 0), na.rm = TRUE) >= 1,
      compra_durables  = rowSums(across(all_of(paste0("p558h", cat_durables, "_6")), ~ .x == 0), na.rm = TRUE) >= 1
    )

  # Uso de cada medio de pago en al menos una compra del grupo
  mod500 <- mod500 %>%
    mutate(
      efectivo_total     = if_else(rowSums(across(all_of(paste0("p558h", cat_total, "_1"))), na.rm = TRUE) >= 1, 1, 0),
      efectivo_basica    = if_else(rowSums(across(all_of(paste0("p558h", cat_basica, "_1"))), na.rm = TRUE) >= 1, 1, 0),
      efectivo_servicios = if_else(rowSums(across(all_of(paste0("p558h", cat_servicios, "_1"))), na.rm = TRUE) >= 1, 1, 0),
      efectivo_durables  = if_else(rowSums(across(all_of(paste0("p558h", cat_durables, "_1"))), na.rm = TRUE) >= 1, 1, 0),

      debito_total     = if_else(rowSums(across(all_of(paste0("p558h", cat_total, "_2"))), na.rm = TRUE) >= 1, 1, 0),
      debito_basica    = if_else(rowSums(across(all_of(paste0("p558h", cat_basica, "_2"))), na.rm = TRUE) >= 1, 1, 0),
      debito_servicios = if_else(rowSums(across(all_of(paste0("p558h", cat_servicios, "_2"))), na.rm = TRUE) >= 1, 1, 0),
      debito_durables  = if_else(rowSums(across(all_of(paste0("p558h", cat_durables, "_2"))), na.rm = TRUE) >= 1, 1, 0),

      credito_total     = if_else(rowSums(across(all_of(paste0("p558h", cat_total, "_3"))), na.rm = TRUE) >= 1, 1, 0),
      credito_basica    = if_else(rowSums(across(all_of(paste0("p558h", cat_basica, "_3"))), na.rm = TRUE) >= 1, 1, 0),
      credito_servicios = if_else(rowSums(across(all_of(paste0("p558h", cat_servicios, "_3"))), na.rm = TRUE) >= 1, 1, 0),
      credito_durables  = if_else(rowSums(across(all_of(paste0("p558h", cat_durables, "_3"))), na.rm = TRUE) >= 1, 1, 0),

      digital_total     = if_else(rowSums(across(all_of(paste0("p558h", cat_total, "_", cod_digital))), na.rm = TRUE) >= 1, 1, 0),
      digital_basica    = if_else(rowSums(across(all_of(paste0("p558h", cat_basica, "_", cod_digital))), na.rm = TRUE) >= 1, 1, 0),
      digital_servicios = if_else(rowSums(across(all_of(paste0("p558h", cat_servicios, "_", cod_digital))), na.rm = TRUE) >= 1, 1, 0),
      digital_durables  = if_else(rowSums(across(all_of(paste0("p558h", cat_durables, "_", cod_digital))), na.rm = TRUE) >= 1, 1, 0)
    )

  # Si no compró nada del grupo, el indicador no aplica
  mod500 <- mod500 %>%
    mutate(
      across(ends_with("_total") & !starts_with("compra"), ~ if_else(compra_total, .x, NA_real_)),
      across(ends_with("_basica") & !starts_with("compra"), ~ if_else(compra_basica, .x, NA_real_)),
      across(ends_with("_servicios") & !starts_with("compra"), ~ if_else(compra_servicios, .x, NA_real_)),
      across(ends_with("_durables") & !starts_with("compra"), ~ if_else(compra_durables, .x, NA_real_))
    )

  mod500 <- mod500 %>%
    mutate(
      dpto = as.integer(substr(ubigeo, 1, 2)),
      dpto = factor(dpto, levels = 1:25,
                    labels = c("Amazonas", "Ancash", "Apurimac", "Arequipa", "Ayacucho",
                               "Cajamarca", "Callao", "Cusco", "Huancavelica", "Huanuco",
                               "Ica", "Junin", "La Libertad", "Lambayeque", "Lima",
                               "Loreto", "Madre de Dios", "Moquegua", "Pasco", "Piura",
                               "Puno", "San Martin", "Tacna", "Tumbes", "Ucayali"))
    )

  mod500_final <- mod500 %>%
    select(year, id_persona, dpto, edad, fac500a,
           starts_with(c("efectivo_", "debito_", "credito_", "digital_")))

  saveRDS(mod500_final, file.path(path_trabajado, paste0("mod500_", x, "_trab.rds")))

  cat("Archivo procesado y guardado para el año", x, "\n")
}

rm(mod500, mod500_final)


# 3. Billetera digital (Yape, Plin, etc.): solo existe desde 2024, va fuera del loop

archivo_2025 <- list.files(path_data, pattern = "enaho01a-2025-500\\.dta$",
                           recursive = TRUE, full.names = TRUE, ignore.case = TRUE)

billetera <- read_dta(archivo_2025[1],
                      col_select = matches("^(conglome|vivienda|hogar|codperso|p208a|p558h)"))
names(billetera) <- tolower(names(billetera))

frq(billetera$p558h1_7)

billetera <- billetera %>%
  mutate(
    id_persona = paste0(conglome, vivienda, hogar, codperso),
    across(starts_with("p558h"), as.numeric)
  ) %>%
  filter(as.numeric(p208a) >= 18, !is.na(p558h1_1)) %>%
  mutate(
    compra_total     = rowSums(across(all_of(paste0("p558h", cat_total, "_6")), ~ .x == 0), na.rm = TRUE) >= 1,
    compra_basica    = rowSums(across(all_of(paste0("p558h", cat_basica, "_6")), ~ .x == 0), na.rm = TRUE) >= 1,
    compra_servicios = rowSums(across(all_of(paste0("p558h", cat_servicios, "_6")), ~ .x == 0), na.rm = TRUE) >= 1,
    compra_durables  = rowSums(across(all_of(paste0("p558h", cat_durables, "_6")), ~ .x == 0), na.rm = TRUE) >= 1,

    billetera_total     = if_else(rowSums(across(all_of(paste0("p558h", cat_total, "_7"))), na.rm = TRUE) >= 1, 1, 0),
    billetera_basica    = if_else(rowSums(across(all_of(paste0("p558h", cat_basica, "_7"))), na.rm = TRUE) >= 1, 1, 0),
    billetera_servicios = if_else(rowSums(across(all_of(paste0("p558h", cat_servicios, "_7"))), na.rm = TRUE) >= 1, 1, 0),
    billetera_durables  = if_else(rowSums(across(all_of(paste0("p558h", cat_durables, "_7"))), na.rm = TRUE) >= 1, 1, 0),

    billetera_total     = if_else(compra_total, billetera_total, NA_real_),
    billetera_basica    = if_else(compra_basica, billetera_basica, NA_real_),
    billetera_servicios = if_else(compra_servicios, billetera_servicios, NA_real_),
    billetera_durables  = if_else(compra_durables, billetera_durables, NA_real_)
  ) %>%
  select(id_persona, starts_with("billetera_"))

mod500_2025 <- readRDS(file.path(path_trabajado, "mod500_2025_trab.rds")) %>%
  left_join(billetera, by = "id_persona")

saveRDS(mod500_2025, file.path(path_trabajado, "mod500_2025_trab.rds"))

rm(billetera, mod500_2025)


# 4. Apilado (pool) de los tres años

mod500_2015 <- readRDS(file.path(path_trabajado, "mod500_2015_trab.rds"))
mod500_2020 <- readRDS(file.path(path_trabajado, "mod500_2020_trab.rds"))
mod500_2025 <- readRDS(file.path(path_trabajado, "mod500_2025_trab.rds"))

mod500_all <- bind_rows(mod500_2015, mod500_2020, mod500_2025)

frq(mod500_all$year)

# Cada indicador queda en una fila por tipo de gasto
mod500_long <- mod500_all %>%
  pivot_longer(cols = matches("_(total|basica|servicios|durables)$"),
               names_to = c(".value", "tipo_gasto"),
               names_pattern = "(.*)_(total|basica|servicios|durables)") %>%
  mutate(tipo_gasto = recode(tipo_gasto,
                             total = "Total",
                             basica = "Canasta básica",
                             servicios = "Servicios",
                             durables = "Bienes durables"))


# 5. Promedios ponderados (factor fac500a) por departamento y año

resumen_total <- mod500_long %>%
  group_by(year, tipo_gasto) %>%
  summarise(
    across(c(efectivo, debito, credito, digital, billetera),
           ~ weighted.mean(.x, w = fac500a, na.rm = TRUE)),
    .groups = "drop"
  ) %>%
  mutate(across(c(efectivo, debito, credito, digital, billetera),
                ~ if_else(is.nan(.x), NA_real_, round(.x * 100, 1))))

resumen_dpto <- mod500_long %>%
  group_by(year, dpto, tipo_gasto) %>%
  summarise(
    across(c(efectivo, debito, credito, digital, billetera),
           ~ weighted.mean(.x, w = fac500a, na.rm = TRUE)),
    .groups = "drop"
  ) %>%
  mutate(across(c(efectivo, debito, credito, digital, billetera),
                ~ if_else(is.nan(.x), NA_real_, round(.x * 100, 1))))

# Se agrega el valor nacional a cada departamento para compararlo en Power BI
resumen_dpto <- resumen_dpto %>%
  left_join(resumen_total, by = c("year", "tipo_gasto"), suffix = c("", "_nac"))


# 6. Tabla nacional para el informe (indicadores por año)

tabla_informe <- resumen_total %>%
  filter(tipo_gasto == "Total") %>%
  select(-tipo_gasto) %>%
  pivot_longer(-year, names_to = "indicador", values_to = "valor") %>%
  pivot_wider(names_from = year, values_from = valor)

tabla_informe


# 7. Exportar las tablas a Excel para Power BI

write.xlsx(resumen_dpto, file.path(path_trabajado, "resumen_dpto.xlsx"), sheetName = "Dpto", overwrite = TRUE)
write.xlsx(resumen_total, file.path(path_trabajado, "resumen_total.xlsx"), sheetName = "Nacional", overwrite = TRUE)
