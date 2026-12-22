
library(tidyverse)

rm(list = ls())

# B2

# B2_panel_comuna: una fila por comuna y elección, 2004 a 2024. Se calcula desde B1 con un script; no se llena a mano, salvo las variables de contexto.


# Identificación comunal --------------------------------------------------

identificacion_comunal <- read_rds("input/alcaldes_electos.rds") |> 
  select(cut = cod_comunal,
         comuna,
         region, anio) |> 
  distinct() |> 
  group_by(comuna) |> 
  mutate(ciclo = 1:n()) |> 
  arrange(comuna, anio)

# Resultado ---------------------------------------------------------------

candidaturas <- read_rds("data/b1.rds")
  
n_candidaturas <- candidaturas |> 
  filter(cargo == "alcalde") |> 
  group_by(anio, comuna, sexo) |> 
  count() |> 
  pivot_wider(names_from = sexo, values_from = n, values_fill = 0) |> 
  mutate(n_cand = sum(H, M),
         n_cand_mujeres = M,
         pct_cand_mujeres = n_cand_mujeres / n_cand) |> 
  select(anio, comuna, n_cand:pct_cand_mujeres)

electo_alcaldesa <- candidaturas |> 
  filter(cargo == "alcalde" & anio != 2004) |> 
  select(anio, comuna, sexo, incumbente) |> 
  mutate(variable = paste0(sexo, "_", incumbente)) |> 
  select(-sexo) |> 
  distinct() |> 
  pivot_wider(names_from = variable, values_from = incumbente, values_fill = 0) |> 
  select(anio, comuna,
         incumbente_mujer = M_1)

n_candidaturas <- n_candidaturas |> 
  left_join(electo_alcaldesa) |> 
  rowwise() |> 
  mutate(n_cand_mujeres_nuevas = n_cand_mujeres - incumbente_mujer,
         pct_cand_mujeres_nuevas = n_cand_mujeres_nuevas / (n_cand - incumbente_mujer)) |> 
  mutate(alguna_candidata = if_else(n_cand_mujeres != 0, 1, 0)) |> 
  select(-incumbente_mujer)

alcaldesas <- candidaturas |> 
  filter(cargo == "alcalde" & anio != 2004 & electo == 1) |> 
  select(anio, comuna, sexo) |> 
  mutate(alcaldesa_electa = if_else(sexo == "H", 0, 1)) |> 
  select(-sexo)

n_candidaturas <- n_candidaturas |> 
  left_join(alcaldesas)








# Alcaldes ----------------------------------------------------------------





# Concejales --------------------------------------------------------------


# Candidatas

# Número de candidatas

num_concejales <- concejales |> 
  group_by(anio, comuna, sexo) |> 
  count() |> 
  mutate(variable = paste0("cand_concejal_", str_to_lower(sexo))) |> 
  ungroup() |> 
  select(-sexo) |> 
  pivot_wider(names_from = variable, values_from = n, values_fill = 0) |> 
  mutate(porc_cand_concejal_mujer = cand_concejal_mujer / (cand_concejal_hombre + cand_concejal_mujer))


# Concejales electos

con_electos <- read_rds("input/concejales_electos.rds")

# Número de concejalas electas

num_con_electos <- con_electos |> 
  group_by(anio, comuna, sexo) |> 
  count() |> 
  mutate(variable = paste0("concejal_", str_to_lower(sexo))) |> 
  ungroup() |> 
  select(-sexo) |> 
  pivot_wider(names_from = variable, values_from = n, values_fill = 0) |> 
  mutate(porc_concejal_mujer = concejal_mujer / (concejal_hombre + concejal_mujer) )

# Unir bases concejales

base_concejales <- num_concejales |> 
  left_join(votos_por_genero) |> 
  left_join(num_con_electos)







# Número de candidatas más porcentaje de mujeres

num_alcaldesa <- alcaldes |> 
  group_by(anio, comuna, sexo) |> 
  count() |> 
  mutate(variable = paste0("cand_alcalde_", str_to_lower(sexo))) |> 
  ungroup() |> 
  select(-sexo) |> 
  pivot_wider(names_from = variable, values_from = n, values_fill = 0) |> 
  mutate(porc_cand_alcalde_mujer = cand_alcalde_mujer / (cand_alcalde_hombre + cand_alcalde_mujer))

# ¿Hay mujeres?

num_alcaldesa <- num_alcaldesa |> 
  mutate(hay_mujeres = if_else(cand_alcalde_mujer != 0, 1, 0))

# ¿Hay alcaldesa electa?

alc_electos <- read_rds("input/alcaldes_electos.rds")

alc_electa <- alc_electos |> 
  select(anio, comuna, sexo, porc_votos) |> 
  mutate(alcaldesa_electa = if_else(sexo == "MUJER", 1, 0))