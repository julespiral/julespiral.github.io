# 03 - Tableau et figures ------------------------------------------------------------

library(tidyverse)
library(treemapify)

descriptifs <- read.csv("projet_session/data/descriptifs_partis.csv")
attention <- read.csv("projet_session/data/attention_parti_enjeu.csv")

ordre_partis <- c("CAQ", "PLQ", "QS", "PQ")

couleurs_partis <- c(
  "CAQ" = "#00A6E0",
  "PLQ" = "#C8102E",
  "QS" = "#F7A21B",
  "PQ" = "#2C3E91"
)


# Tableau 1 : interventions, phrases et mentions par parti ------------------

tableau_descriptifs <- descriptifs |>
  arrange(match(parti, ordre_partis)) |>
  bind_rows(
    descriptifs |>
      summarise(across(-parti, sum)) |>
      mutate(parti = "Total")
  ) |>
  mutate(
    part_avec_enjeu = 100 * phrases_avec_enjeu / phrases,
    part_mentions = 100 * mentions / sum(mentions[parti != "Total"])
  ) |>
  select(parti, deputes, interventions, phrases, part_avec_enjeu, mentions, part_mentions)

tableau_descriptifs

write.csv(tableau_descriptifs, "projet_session/data/tableau_descriptifs.csv", row.names = FALSE)


# Figure 1 : part de l'agenda de chaque parti -----------------------------

# Calcul de la part de chaque enjeu
parts <- attention |>
  group_by(parti) |>
  mutate(
    part = 100 * n / sum(n),
    etiquette = paste0(enjeu, "\n", format(round(part, 1), nsmall = 1, decimal.mark = ",", trim = TRUE), "\u00a0%")
  ) |>
  ungroup() |>
  mutate(parti = factor(parti, levels = ordre_partis))

# Graphique
g1 <- ggplot(parts, aes(area = part, fill = parti, label = etiquette)) +
  geom_treemap(aes(alpha = part), colour = "#FAFAF8", size = 2, start = "topleft") +
  geom_treemap_text(
    family = "Times", colour = "grey10", place = "topleft", start = "topleft",
    size = 10, min.size = 3, reflow = TRUE
  ) +
  scale_fill_manual(values = couleurs_partis) +
  scale_alpha(range = c(0.25, 0.75)) +
  facet_wrap(~ parti, ncol = 2) +
  theme_void(base_family = "Times") +
  theme(
    legend.position = "none",
    strip.text = element_text(face = "bold", size = 13, hjust = 0, margin = margin(t = 6, b = 4)),
    panel.spacing = unit(1.2, "lines")
  )

g1
ggsave("projet_session/images/g1_part_agenda.png", g1, width = 8, height = 8, bg = "#FAFAF8")


# Figure 2 : rang des cinq principaux enjeux de chaque parti ---------------

# Calcul du rang de chaque enjeu
rangs <- attention |>
  group_by(parti) |>
  mutate(rang = rank(-pourcentage, ties.method = "first")) |>
  ungroup() |>
  mutate(top5 = rang <= 5)

# Nombre de top 5 où chaque enjeu apparaît
presence_top5 <- rangs |>
  group_by(enjeu) |>
  summarise(nb_partis = sum(top5), part_moyenne = mean(pourcentage)) |>
  arrange(nb_partis, part_moyenne)

presence_top5

# Préparation des données du graphique
rangs_graphique <- rangs |>
  mutate(
    parti = factor(parti, levels = ordre_partis),
    enjeu = factor(enjeu, levels = presence_top5$enjeu),
    texte = case_when(
      !top5 ~ "",
      rang == 1 ~ "1er",
      TRUE ~ paste0(rang, "e")
    )
  )

# Graphique
g2 <- ggplot(rangs_graphique, aes(x = parti, y = enjeu)) +
  geom_tile(aes(fill = top5), color = "#FAFAF8", linewidth = 1) +
  geom_text(aes(label = texte), family = "Times", color = "white", fontface = "bold", size = 3.5) +
  scale_fill_manual(values = c("TRUE" = "#4D4D4D", "FALSE" = "grey93")) +
  scale_x_discrete(position = "top") +
  labs(x = NULL, y = NULL) +
  theme_minimal(base_size = 12, base_family = "Times") +
  theme(
    legend.position = "none",
    plot.background = element_rect(fill = "#FAFAF8", colour = NA),
    panel.grid = element_blank(),
    axis.text.x = element_text(face = "bold", size = 12, color = "grey10"),
    axis.text.y = element_text(size = 11, color = "grey10")
  )

g2
ggsave("projet_session/images/g2_top5_partis.png", g2, width = 8, height = 5.5, bg = "#FAFAF8")


# Figure 3 : enjeux surreprésentés dans l'agenda de chaque parti ------------

# Calcul de l'écart avec les trois autres partis
ecarts <- attention |>
  group_by(enjeu) |>
  mutate(n_autres = sum(n) - n) |>
  group_by(parti) |>
  mutate(
    pourcentage_autres = 100 * n_autres / sum(n_autres),
    ecart = pourcentage - pourcentage_autres
  ) |>
  ungroup()

# Trois plus grands écarts de chaque parti
top3_ecarts <- ecarts |>
  group_by(parti) |>
  slice_max(ecart, n = 3) |>
  ungroup() |>
  mutate(
    parti = factor(parti, levels = ordre_partis),
    texte = paste0("+", format(round(ecart, 1), nsmall = 1, decimal.mark = ",", trim = TRUE)),
    enjeu_parti = reorder(paste(enjeu, parti, sep = "___"), ecart)
  )

top3_ecarts

# Graphique
g3 <- ggplot(top3_ecarts, aes(x = ecart, y = enjeu_parti, fill = parti)) +
  geom_col(width = 0.7) +
  geom_text(aes(label = texte), family = "Times", hjust = -0.15, size = 3.8) +
  facet_grid(parti ~ ., scales = "free_y", space = "free_y", switch = "y") +
  scale_y_discrete(labels = function(x) sub("___.*", "", x)) +
  scale_x_continuous(limits = c(0, 6.6), breaks = 0:6, expand = expansion(mult = c(0, 0))) +
  scale_fill_manual(values = couleurs_partis) +
  labs(x = "Écart avec les trois autres partis réunis (points de pourcentage)", y = NULL) +
  theme_minimal(base_size = 12, base_family = "Times") +
  theme(
    legend.position = "none",
    plot.background = element_rect(fill = "#FAFAF8", colour = NA),
    panel.grid.minor = element_blank(),
    panel.grid.major.y = element_blank(),
    strip.text.y.left = element_text(face = "bold", size = 12, angle = 0),
    strip.placement = "outside",
    axis.text.y = element_text(size = 11, color = "grey10"),
    axis.title.x = element_text(margin = margin(t = 8)),
    panel.spacing.y = unit(0, "lines")
  )

g3
ggsave("projet_session/images/g3_ecarts_partis.png", g3, width = 8, height = 5.5, bg = "#FAFAF8")