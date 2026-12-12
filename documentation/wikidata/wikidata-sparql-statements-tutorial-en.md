  # Wikidata SPARQL Tutorial: Statement Queries

Chat with the Google AI Mode assistant on December 10th 2026


## User
wikidata sparql tutorial specific to statements queries

---

## Assistant

To query **Wikidata statements**—including their qualifiers, references, and ranks—you need to understand the difference between **truthy direct triples (`wdt:`)** and **full statement nodes (`p:` / `ps:` / `pq:`)**.

### 1. The Wikidata Statement Data Model
In Wikidata, every claim on an item's page is stored as a **Statement node** (a middleman entity) rather than just a simple `Subject -> Predicate -> Object` link.

Depending on how much detail you need, you use different prefixes to traverse this structure:

| **Prefix** | **Role** | **Connects...** | **Example (`P1082` = population)** |
|---|---|---|---|
| **`wd:`** | Item | — | `wd:Q70` (Bern) |
| **`wdt:`** | Truthy Direct Value | Item → Best Value (skips qualifiers/references) | `wd:Q70 wdt:P1082 ?pop` |
| **`p:`** | Statement Link | Item → Statement Node | `wd:Q70 p:P1082 ?statement` |
| **`ps:`** | Statement Value | Statement Node → Main Value | `?statement ps:P1082 ?pop` |
| **`pq:`** | Qualifier | Statement Node → Qualifier Value | `?statement pq:P585 ?date` (point in time) |
| **`prov:wasDerivedFrom`** | Reference Link | Statement Node → Reference Node | `?statement prov:wasDerivedFrom ?ref` |
| **`pr:`** | Reference Value | Reference Node → Source Value | `?ref pr:P248 ?source` (stated in) |

---

### 2. Querying Direct Truthy Statements (`wdt:`)
Use `wdt:` when you only want the current, highest-ranked ("best") values and do not care about qualifiers or historical values.

```sparql
# Get the current (truthy) population of Bern (Q70)
SELECT ?population WHERE {
  wd:Q70 wdt:P1082 ?population .
}
```
*Note: `wdt:` ignores statements with a "deprecated" rank, and if there are "preferred" statements, it ignores "normal" ones.*

---

### 3. Querying Statement Nodes & Qualifiers (`p:` + `ps:` + `pq:`)
To access **all** statements (including historical or non-preferred ones) or to read **qualifiers** (like dates, roles, or locations), step through the statement node.

```sparql
# Get all population statements for Bern (Q70) along with their "point in time" (P585) qualifier
SELECT ?population ?date WHERE {
  wd:Q70 p:P1082 ?statement .          # 1. Jump from Item to Statement node
  ?statement ps:P1082 ?population .    # 2. Get the main value from the Statement
  OPTIONAL { 
    ?statement pq:P585 ?date .         # 3. Get the qualifier attached to that same Statement
  }
}
ORDER BY DESC(?date)
```
**Why `OPTIONAL` is critical:** If a statement lacks that qualifier, omitting `OPTIONAL` will drop the entire row from your results.

---

### 4. Querying References (`prov:wasDerivedFrom` + `pr:`)
References are attached to the statement node via `prov:wasDerivedFrom`, and their properties use the `pr:` prefix.

```sparql
# Get population statements for Bern and where they were "stated in" (P248)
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

### 5. Filtering by Statement Rank (`wikibase:rank`)
When using `p:` and `ps:`, Wikidata returns **all** statements regardless of rank (Preferred, Normal, or Deprecated). To filter by rank or exclude deprecated statements:

```sparql
SELECT ?population ?rank WHERE {
  wd:Q70 p:P1082 ?statement .
  ?statement ps:P1082 ?population .
  ?statement wikibase:rank ?rank .
  
  # Exclude deprecated statements
  FILTER(?rank != wikibase:DeprecatedRank)
  
  # Or keep only Preferred rank:
  # FILTER(?rank = wikibase:PreferredRank)
}
```
---

### 6. Dynamic Property Inspection (`wikibase:claim`)
If you want to inspect **every statement** on an item without hardcoding `P`-numbers, link a generic property variable `?prop` to its `p:` predicate using `wikibase:claim`.

```sparql
# List all properties and statement counts for Bern (Q70)
SELECT ?prop ?propLabel (COUNT(?statement) AS ?count) WHERE {
  wd:Q70 ?p ?statement .
  ?prop wikibase:claim ?p .
  SERVICE wikibase:label { bd:serviceParam wikibase:language "en". }
}
GROUP BY ?prop ?propLabel
ORDER BY DESC(?count)
```


# Wikidata Property P463 ("member of")

## User
wikidata P463

## Assistant
**Wikidata property P463 is "member of"**, which identifies an organization, club, or musical group that a subject belongs to.

### Usage Guidelines
* **Appropriate subjects.** Use Wikidata Property:P463 for people or entities belonging to formal groups, such as academies (e.g., the Royal Society of Edinburgh), bands, clubs, or international organizations.
* **Exclusions.** Do not use it to indicate membership in ethnic or social groups.

---

## User
What are the possible qualifiers for this property used as statement, notably the qualifiers about begin and end date?

## Assistant
For **member of (P463)**, the standard date qualifiers are **start time (P580)** and **end time (P582)**.

According to the allowed qualifiers constraint on Wikidata Property:P463, the primary qualifiers used to contextualize a membership statement include:

### Time & Duration Qualifiers
* **start time (P580).** Indicates when the subject joined the organization or group.
* **end time (P582).** Indicates when the membership ended.
* **point in time (P585).** Used when membership is only verified for a specific date or year, and exact start/end dates are unknown.

### Role & Context Qualifiers
* **subject has role (P2868).** Specifies the member's role or status within the group (e.g., *founding member*, *fellow*, *honorary member*).
* **object of statement has role (P3831).** Describes the role the organization plays in relation to the subject.
* **affiliation (P1416).** Specifies a particular sub-section, division, or chapter of the organization the member belongs to.
* **end cause (P1534).** Explains why the membership ended (e.g., *resignation*, *expulsion*, *death*).
* **identity of subject in context (P4649) / identity of object in context (P4650).** Used when the subject or organization operated under a different name or stage name during that specific membership.

*(Note: If you need to represent membership in a sports team, political party, or ethnic group, Wikidata recommends using more specific properties like **member of sports team (P54)**, **member of political party (P102)**, or **ethnic group (P172)** instead of P463.)*
