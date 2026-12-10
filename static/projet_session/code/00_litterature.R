# 00 - Recherche de la littérature dans OpenAlex -----------------------------

# OpenAlex (openalex.org) est une base bibliographique ouverte.
# Son API gratuite donne, pour chaque texte, son nombre de citations.
# On cherche chaque mot-clé dans le titre et le résumé des textes de science
# politique, puis on garde les plus cités.

library(tidyverse)
library(jsonlite)

mots_cles <- c(
  "issue ownership",
  "issue competition",
  "issue convergence",
  "party system agenda",
  "saliency theory",
  "issue salience party competition",
  "agenda setting parliament",
  "parliamentary questions agenda",
  "comparative agendas project"
)

chercher_openalex <- function(mot_cle, n = 25) {
  url <- paste0(
    "https://api.openalex.org/works",
    "?filter=title_and_abstract.search:", URLencode(paste0('"', mot_cle, '"'), reserved = TRUE),
    ",primary_topic.subfield.id:3320",  # science politique et relations internationales
    "&sort=cited_by_count:desc",
    "&per-page=", n,
    "&select=id,doi,display_name,publication_year,cited_by_count,authorships,primary_location"
  )
  resultats <- fromJSON(url, simplifyVector = FALSE)$results

  tibble(
    mot_cle = mot_cle,
    titre = map_chr(resultats, "display_name", .default = NA),
    annee = map_int(resultats, "publication_year", .default = NA),
    citations = map_int(resultats, "cited_by_count", .default = NA),
    auteurs = map_chr(resultats, ~ paste(map_chr(.x$authorships, c("author", "display_name"), .default = ""), collapse = ", ")),
    revue = map_chr(resultats, ~ .x$primary_location$source$display_name %||% NA),
    doi = map_chr(resultats, "doi", .default = NA)
  )
}

litterature <- map(mots_cles, chercher_openalex) |>
  list_rbind()

# Un même texte peut sortir pour plusieurs mots-clés : on le garde une fois
litterature <- litterature |>
  group_by(doi, titre) |>
  summarise(
    mots_cles = paste(unique(mot_cle), collapse = " ; "),
    across(c(annee, citations, auteurs, revue), first),
    .groups = "drop"
  ) |>
  arrange(desc(citations))

litterature |> select(titre, annee, citations) |> print(n = 40)

write.csv(litterature, "projet_session/data/litterature_openalex.csv", row.names = FALSE)


# Sélection et fichier .bib ---------------------------------------------------

# Textes retenus parmi les plus cités : ceux qui portent sur la question
# (quels enjeux les partis mettent de l'avant) et dont on a pu lire le résumé.
doi_retenus <- c(
  "10.2307/2111797",                    # Petrocik (1996)
  "10.1080/01402382.2015.1039374",      # Budge (2015)
  "10.1111/j.1467-9248.2007.00686.x",   # Green-Pedersen (2007)
  "10.1111/j.1475-6765.2009.01897.x",   # Green-Pedersen et Mortensen (2010)
  "10.2307/1519925",                    # Sigelman et Buell (2004)
  "10.1111/j.1540-5907.2006.00212.x",   # Kaplan, Park et Ridout (2006)
  "10.1111/1467-9248.12121",            # Green-Pedersen et Mortensen (2015)
  "10.1080/01402382.2014.911483",       # Wagner et Meyer (2014)
  "10.1111/1475-6765.12017",            # Dolezal et al. (2014)
  "10.1177/0010414011405168",           # Vliegenthart et Walgrave (2011)
  "10.1093/oso/9780198835332.003.0002"  # Bevan (2019)
)

# doi.org renvoie la notice BibTeX officielle de chaque texte
notice_bibtex <- function(doi) {
  httr2::request(paste0("https://doi.org/", doi)) |>
    httr2::req_headers(Accept = "application/x-bibtex; charset=utf-8") |>
    httr2::req_perform() |>
    httr2::resp_body_string()
}

notices <- map_chr(doi_retenus, notice_bibtex)

# Notices brutes ; references.bib en est la version vérifiée à la main
# (clés de citation simplifiées, pages complètes, année du numéro pour Green-Pedersen et Mortensen 2015)
writeLines(notices, "projet_session/data/references_brutes.bib")
