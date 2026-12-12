# Tutoriel SPARQL Wikidata : les requêtes sur les déclarations (statements)

Discuté avec l'assistant Google AI Mode le 10 décembre 2026

## Utilisateur

Tutoriel sparql wikidata-spécifique aux requêtes sur les *statements*
-----------------------------------------------------------------------

## Assistant

Pour interroger les **déclarations (statements) de Wikidata** — c'est-à-dire leurs qualificateurs, leurs références et leurs rangs — vous devez comprendre la différence entre les **triplets directs « truthy » (`wdt:`)** et les *assertions/affirmations* (statements) ou **nœuds de déclaration complets (`p:` / `ps:` / `pq:`)**.

### 1. Le modèle de données des déclarations dans Wikidata

Dans Wikidata, chaque affirmation (claim) presente sur la page d'un élément est stockée sous la forme d'un **nœud de déclaration (Statement)** (une entité intermédiaire) et non d'un simple lien `Sujet -> Prédicat -> Objet`.

Selon le niveau de détail dont vous avez besoin, vous utilisez différents préfixes pour traverser cette structure :


| **Préfixe**              | **Rôle**                          | **Relie...**                                                       | **Exemple (`P1082` = population)**         |
| ------------------------- | ---------------------------------- | ------------------------------------------------------------------ | ------------------------------------------ |
| **`wd:`**                 | Élément                          | —                                                                 | `wd:Q70` (Berne)                           |
| **`wdt:`**                | Valeur directe « truthy »        | Élément → Meilleure valeur (ignore qualificateurs/références) | `wd:Q70 wdt:P1082 ?pop`                    |
| **`p:`**                  | Lien vers l'assertion/déclaration | Élément → Nœud de déclaration                                 | `wd:Q70 p:P1082 ?statement`                |
| **`ps:`**                 | Valeur de la déclaration          | Nœud de déclaration → Valeur principale                         | `?statement ps:P1082 ?pop`                 |
| **`pq:`**                 | Qualificateur                      | Nœud de déclaration → Valeur du qualificateur                   | `?statement pq:P585 ?date` (date / moment) |
| **`prov:wasDerivedFrom`** | Lien vers la référence           | Nœud de déclaration → Nœud de référence                      | `?statement prov:wasDerivedFrom ?ref`      |
| **`pr:`**                 | Valeur de la référence           | Nœud de référence → Valeur de la source                        | `?ref pr:P248 ?source` (déclaré dans)    |

---

### 2. Interroger les énoncés directs « valides » (`wdt:`)

Utilisez `wdt:` lorsque vous ne souhaitez obtenir que les valeurs actuelles et les mieux classées (« meilleures »), sans tenir compte des qualificatifs ni des valeurs historiques.

```sparql
# Obtenir la population actuelle (truthy) de Berne (Q70)
SELECT ?population WHERE {
wd:Q70 wdt:P1082 ?population .
}
```

*Remarque : `wdt:` ignore les énoncés dont le rang est « déprécié » et, s'il existe des énoncés « privilégiés », il ignore ceux de rang « normal ».*
-------------------------------------------------------------------------------------------------------------------------------------------------------------------

### 3. Interroger les nœuds d'énoncé et les qualificatifs (`p:` + `ps:` + `pq:`)

Pour accéder à **tous** les énoncés (y compris les énoncés historiques ou non privilégiés) ou pour lire les **qualificatifs** (dates, rôles, lieux, etc.), passez par le nœud d'énoncé.

```sparql
# Obtenir tous les énoncés de population de Berne (Q70) ainsi que leur qualificatif « date » (P585)
SELECT ?population ?date WHERE {
wd:Q70 p:P1082 ?statement .          # 1. Passer de l'élément au nœud d'énoncé
?statement ps:P1082 ?population .    # 2. Récupérer la valeur principale de l'énoncé
OPTIONAL { 
?statement pq:P585 ?date .         # 3. Récupérer le qualificatif lié à cet énoncé
}
}
ORDER BY DESC(?date)
```

**Pourquoi `OPTIONAL` est essentiel :** si un énoncé ne possède pas ce qualificatif, omettre `OPTIONAL` supprimera toute la ligne de vos résultats.
-------------------------------------------------------------------------------------------------------------------------------------------------------

### 4. Interroger les références (`prov:wasDerivedFrom` + `pr:`)

Les références sont rattachées au nœud d'énoncé via `prov:wasDerivedFrom`, et leurs propriétés utilisent le préfixe `pr:`.

```sparql
# Obtenir les énoncés de population de Berne et la source dans laquelle ils sont « énoncés » (P248)
SELECT ?population ?sourceLabel WHERE {
wd:Q70 p:P1082 ?statement .
?statement ps:P1082 ?population .
OPTIONAL {
?statement prov:wasDerivedFrom ?refNode .
?refNode pr:P248 ?source .
}
SERVICE wikibase:label { bd:serviceParam wikibase:language "en". }
}
```

---

### 5. Filtrer par rang d'énoncé (`wikibase:rank`)

Lorsque vous utilisez `p:` et `ps:`, Wikidata renvoie **tous** les énoncés, quel que soit leur rang (privilégié, normal ou déprécié). Pour filtrer par rang ou exclure les énoncés dépréciés :

```sparql
SELECT ?population ?rank WHERE {
wd:Q70 p:P1082 ?statement .
?statement ps:P1082 ?population .
?statement wikibase:rank ?rank .
# Exclure les énoncés dépréciés
FILTER(?rank != wikibase:DeprecatedRank)
# Ou ne conserver que le rang « privilégié » :
# FILTER(?rank = wikibase:PreferredRank)
}
```

---

### 6. Inspection dynamique des propriétés (`wikibase:claim`)

Si vous souhaitez examiner **chaque énoncé** d'un élément sans coder en dur les numéros `P`, liez une variable de propriété générique `?prop` à son prédicat `p:` au moyen de `wikibase:claim`.

```sparql
# Lister toutes les propriétés et le nombre d'énoncés pour Berne (Q70)
SELECT ?prop ?propLabel (COUNT(?statement) AS ?count) WHERE {
wd:Q70 ?p ?statement .
?prop wikibase:claim ?p .
SERVICE wikibase:label { bd:serviceParam wikibase:language "en". }
}
GROUP BY ?prop ?propLabel
ORDER BY DESC(?count)
```

---

# Propriété Wikidata P463 (« membre de »)

## Utilisateur

wikidata P463

## Assistant

**La propriété Wikidata P463 est « membre de »**, qui identifie une organisation, un club ou un groupe musical auquel appartient le sujet.

### Directives d'utilisation

* **Sujets appropriés.** Utilisez la propriété Wikidata P463 pour les personnes ou entités appartenant à des groupes formels, tels que des académies (par ex. la Royal Society of Edinburgh), des groupes de musique, des clubs ou des organisations internationales.
* **Exclusions.** Ne l'utilisez pas pour indiquer l'appartenance à des groupes ethniques ou sociaux.

---

## Utilisateur

Quels sont les qualificatifs possibles pour cette propriété lorsqu'elle est utilisée comme énoncé, en particulier ceux concernant la date de début et la date de fin ?

## Assistant

Pour **membre de (P463)**, les qualificatifs de date standards sont **date de début (P580)** et **date de fin (P582)**.
Selon la contrainte de qualificatifs autorisés sur la propriété Wikidata P463, les principaux qualificatifs servant à contextualiser un énoncé d'appartenance sont :

### Qualificatifs de temps et de durée

* **date de début (P580).** Indique quand le sujet a rejoint l'organisation ou le groupe.
* **date de fin (P582).** Indique quand l'appartenance a pris fin.
* **date (P585).** À utiliser lorsque l'appartenance n'est vérifiée que pour une date ou une année précise, et que les dates exactes de début et de fin sont inconnues.

### Qualificatifs de rôle et de contexte

* **le sujet a pour rôle (P2868).** Précise le rôle ou le statut du membre au sein du groupe (par ex. *membre fondateur*, *membre correspondant*, *membre d'honneur*).
* **rôle de l'objet de l'instruction (P3831).** Décrit le rôle joué par l'organisation à l'égard du sujet.
* **affiliation (P1416).** Précise la sous-section, la division ou la section locale de l'organisation auquel le membre appartient.
* **cause de fin (P1534).** Explique pourquoi l'appartenance a pris fin (par ex. *démission*, *exclusion*, *décès*).
* **identité du sujet dans le contexte (P4649) / identité de l'objet dans le contexte (P4650).** À utiliser lorsque le sujet ou l'organisation a agi sous un nom différent ou sous un nom de scène pendant cette appartenance particulière.
  *(Remarque : si vous devez représenter l'appartenance à une équipe sportive, à un parti politique ou à un groupe ethnique, Wikidata recommande d'utiliser des propriétés plus spécifiques telles que **membre de l'équipe sportive (P54)**, **membre d'un parti politique (P102)** ou **groupe ethnique (P172)** plutôt que P463.)*
