# 02 - Nettoyer les données ------------------------------------------------

library(tidyverse)

phrases_43 <- read.csv("projet_session/data/phrases_43.csv") |>
  mutate(event_date = as.Date(event_date))

glimpse(phrases_43)

# Qui parle : partis et niveau d'appariement des orateurs
count(phrases_43, party)
count(phrases_43, match_level)

# On retire la parole de la présidence (elle n'est pas partisane)
phrases_43 <- phrases_43 |>
  filter(match_level != "presiding_officer")

# On garde les quatre partis reconnus : on retire les indépendants et le PCQ
# (un transfuge compte pour son parti d'origine jusqu'à son départ)
phrases_43 <- phrases_43 |>
  filter(party %in% c("caq", "plq", "qs", "pq"))

# Combien de phrases n'ont aucun thème
phrases_43 |>
  mutate(sans_theme = themes_detected == "") |>
  count(sans_theme)

# On garde les phrases avec au moins un thème
phrases_themes <- phrases_43 |>
  filter(themes_detected != "")

# Une phrase peut avoir plusieurs thèmes : une ligne par thème
mentions <- phrases_themes |>
  separate_rows(themes_detected, sep = ",") |>
  rename(enjeu = themes_detected)

# Noms des 21 thèmes du CAP en français
noms_enjeux <- c(
  macroeconomics = "Macroéconomie",
  health = "Santé",
  governments_governance = "Gouvernement et gouvernance",
  labor = "Travail et emploi",
  education = "Éducation",
  housing = "Logement",
  social_welfare = "Services sociaux",
  law_and_crime = "Justice et criminalité",
  rights_liberties_minorities_discrimination = "Droits et libertés",
  transportation = "Transport",
  environment = "Environnement",
  energy = "Énergie",
  culture_nationalism = "Culture et nationalisme",
  public_lands = "Territoire et ressources",
  domestic_commerce = "Commerce intérieur",
  immigration = "Immigration",
  technology = "Technologie",
  agriculture = "Agriculture",
  foreign_trade = "Commerce extérieur",
  international_affairs = "Affaires internationales",
  defense = "Défense"
)

noms_partis <- c(
  caq = "CAQ", plq = "PLQ", qs = "QS", pq = "PQ"
)

mentions <- mentions |>
  mutate(
    enjeu = noms_enjeux[enjeu],
    parti = noms_partis[party]
  )

# Vérification : aucun thème ni parti sans nom
count(mentions, enjeu, sort = TRUE)
count(mentions, parti, sort = TRUE)

# Attention de chaque parti à chaque enjeu, en % de son propre agenda
attention <- mentions |>
  count(parti, enjeu) |>
  group_by(parti) |>
  mutate(pourcentage = 100 * n / sum(n)) |>
  ungroup()

# Chaque parti doit totaliser 100 %
attention |> group_by(parti) |> summarise(total = sum(pourcentage))

# Statistiques descriptives par parti
descriptifs <- phrases_43 |>
  group_by(party) |>
  summarise(
    deputes = n_distinct(person_id),
    interventions = n_distinct(paste(event_date, intervention_id)),
    phrases = n(),
    phrases_avec_enjeu = sum(themes_detected != "")
  ) |>
  mutate(parti = noms_partis[party]) |>
  left_join(count(mentions, parti, name = "mentions"), by = "parti") |>
  select(parti, deputes, interventions, phrases, phrases_avec_enjeu, mentions)

descriptifs

write.csv(descriptifs, "projet_session/data/descriptifs_partis.csv", row.names = FALSE)
write.csv(mentions, "projet_session/data/mentions.csv", row.names = FALSE)
write.csv(attention, "projet_session/data/attention_parti_enjeu.csv", row.names = FALSE)
