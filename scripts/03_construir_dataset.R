# Une Aduanas (+ ODEPA opcional) y tipo de cambio en el panel mensual
# data/processed/dataset.rds

source("scripts/_cargar.R")

d <- construir_dataset()

message("Dataset: ", nrow(d), " filas especie-mercado-mes, ",
        format(min(d$mes), "%Y-%m"), " a ", format(max(d$mes), "%Y-%m"))
print(d |>
        group_by(especie) |>
        summarise(meses = n_distinct(mes), toneladas = round(sum(kilos) / 1000),
                  fob_kg_prom = round(sum(fob) / sum(kilos), 2)) |>
        arrange(desc(toneladas)))

otros <- paises_sin_mercado()
if (nrow(otros)) {
  message("\nPaíses agrupados en 'Otros' (ajusta MERCADOS en R/config.R si corresponde):")
  print(otros)
}
