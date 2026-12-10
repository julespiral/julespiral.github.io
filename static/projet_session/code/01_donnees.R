# 01 - Charger les données d'Agora+ ---------------------------------------

library(tube)
library(tidyverse)

# Connexion à la plateforme Ellipse (clés AWS dans ~/.Renviron)
con <- ellipse_connect(env = "PROD", database = "datamarts")

# Les tables d'Agora+ sur l'Assemblée nationale
ellipse_discover(con)

# La table des phrases : une ligne = une phrase prononcée en Chambre
phrases <- ellipse_query(con, "agora_datamart-agora_decideurs_qc_phrases")

# À quoi ressemble la table
phrases |> head(5) |> collect() |> glimpse()

# Combien de phrases par législature
phrases |> count(legislature) |> collect()

# On garde la 43e législature (2022-2026) et les colonnes utiles
phrases_43 <- phrases |>
  filter(legislature == 43) |>
  select(event_date, intervention_id, person_id, matched_name, party, match_level, themes_detected) |>
  collect()

ellipse_disconnect(con)

# Sauvegarde locale pour ne pas réinterroger AWS à chaque fois
write.csv(phrases_43, "projet_session/data/phrases_43.csv", row.names = FALSE)
