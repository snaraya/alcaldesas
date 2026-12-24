library(tidyverse)


candidatos <- read_rds("data/B1_candidaturas.rds") |> 
  select(cut, comuna, anio, id_persona, nombre, sexo) |> 
  distinct()


candidatos_id_dup <- candidatos |> 
  group_by(id_persona, sexo) |> 
  count() |> 
  pivot_wider(names_from = sexo, values_from = n) |> 
  filter(!is.na(H) & !is.na(M)) |> 
  select(id_persona) |> 
  pull()

candidatos_duplicados <- candidatos |> 
  filter(id_persona %in% candidatos_id_dup)

#writexl::write_xlsx(candidatos_duplicados, "input/candidatos_dup.xlsx")
