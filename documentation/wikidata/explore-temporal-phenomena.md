In this document we explore memberships in organisations as an example of social temporal phenomena.

## Memberships

### Explore the memberships

Use the Wikidata property [P463 is member](https://www.wikidata.org/wiki/Property:P463) of but also consider the [P39 position held](https://www.wikidata.org/wiki/Property:P39) property and reflect about the semantic difference.

```
SELECT DISTINCT ?person ?organisation
WHERE
  {  
    { ?person wdt:P106 wd:Q11063 }   # astronomer
    UNION { ?person wdt:P101 wd:Q333 }   # astronomy
    UNION { ?person wdt:P106 wd:Q169470 } # physicist
    UNION { ?person wdt:P101 wd:Q413 }   # physics

    ?person wdt:P31 wd:Q5 ;
            wdt:P569 ?birthDate .
    FILTER( 1780 < year(?birthDate) && year(?birthDate) < 1981 )

    ?person wdt:P463 ?organisation . 

      }
ORDER BY ?person ?organisation
LIMIT 200

```

### Number of memberships

30081 on December 10th 2026

```
SELECT (COUNT(*) as ?num)
WHERE
  {  
    { ?person wdt:P106 wd:Q11063 }   # astronomer
    UNION { ?person wdt:P101 wd:Q333 }   # astronomy
    UNION { ?person wdt:P106 wd:Q169470 } # physicist
    UNION { ?person wdt:P101 wd:Q413 }   # physics

    ?person wdt:P31 wd:Q5 ;
            wdt:P569 ?birthDate .
    FILTER( 1780 < year(?birthDate) && year(?birthDate) < 1981 )

    ?person wdt:P463 ?organisation . 
      }

```

### Explore memberships with labels

```
SELECT DISTINCT ?person ?organisation ?labelperson  ?labelOrga
WHERE
  {  
    { ?person wdt:P106 wd:Q11063 }   # astronomer
    UNION { ?person wdt:P101 wd:Q333 }   # astronomy
    UNION { ?person wdt:P106 wd:Q169470 } # physicist
    UNION { ?person wdt:P101 wd:Q413 }   # physics

    ?person wdt:P31 wd:Q5 ;
            wdt:P569 ?birthDate .
    FILTER( 1780 < year(?birthDate) && year(?birthDate) < 1981 )

    ?person wdt:P463 ?organisation ; 
            rdfs:label ?labelperson . 
    ?organisation rdfs:label ?labelOrga

    FILTER (lang(?labelperson) IN ('en'))
    FILTER (lang(?labelOrga) IN ('en'))

      }
ORDER BY ?person ?organisation
LIMIT 200

```



## Memberships as statements

Cf. the [Wikidata documentation about statements](https://www.wikidata.org/wiki/Help:Statements) 

See also [this tutorial (English)](./wikidata-sparql-statements-tutorial-en.md) or [in French](./wikidata-sparql-statements-tutorial-fr.md) that summarizes the way you query the Wikidata statements.


### Membership with role

* P2868: subject has role. Specifies the member's role or status within the group (e.g., founding member, fellow, honorary member).


```
PREFIX wd: <http://www.wikidata.org/entity/>


select ?s ?sLabel ?o1 ?o1Label ?o2 ?o2Label

   where {?s  wdt:P31 wd:Q5;
       # membership
      p:P463 ?st1.
        # organisation
        ?st1 ps:P463 ?o1;
        # role  
             pq:P2868 ?o2
    SERVICE wikibase:label { bd:serviceParam wikibase:language "en". }
   }
LIMIT 100
```



### Role with membership


Now we shift the properties in the query and look for statements about 'subject has role' and the corresponding organisation.

We can observe that in the Wikidata semantics you can express the same content in different way, which is confusing and leads to inconsistencies.


```
PREFIX wd: <http://www.wikidata.org/entity/>


select ?s ?sLabel ?o1 ?o1Label ?o2 ?o2Label

   where {?s  wdt:P31 wd:Q5;
      # subject has role
      p:P2868 ?st1.
        # organisation
        ?st1 ps:P2868 ?o1;
        # membership  
             pq:P463 ?o2
    SERVICE wikibase:label { bd:serviceParam wikibase:language "en". }
   }
LIMIT 100
```


### Role with organisation directed by the person

```
PREFIX wd: <http://www.wikidata.org/entity/>


select ?s ?sLabel ?o1 ?o1Label ?o2 ?o2Label

   where {?s  wdt:P31 wd:Q5;
      # subject has role
      p:P2868 ?st1.
        ?st1 ps:P2868 ?o1;
        # organisation directed by office or position
             pq:P2389 ?o2
    SERVICE wikibase:label { bd:serviceParam wikibase:language "en". }
   }
LIMIT 100
```




## Query about memberships in an organisation, with optional dates if known

In this query we must step outside the classic framework of the simple 'member of' property and work through the assertion, the *statement*. A _Wikidata_ statement appears in some ways as a temporal entity, even when it only links together two main entities, such as a property.



```
     SELECT DISTINCT ?person ?personLabel ?birthDate ?statement 
     ?organisation ?organisationLabel 
     ?startTime ?endTime
    where {
    
         { ?person wdt:P106 wd:Q11063 }   # astronomer
          UNION { ?person wdt:P101 wd:Q333 }   # astronomy
          UNION { ?person wdt:P106 wd:Q169470 } # physicist
          UNION { ?person wdt:P101 wd:Q413 }   # physics

          ?person wdt:P31 wd:Q5 ;
                  wdt:P569 ?birthDate ;

                  # member of
                  p:P463 ?statement.

          FILTER( 1780 < year(?birthDate) && year(?birthDate) < 1981 )
                  
                  ?statement ps:P463 ?organisation.
                
      OPTIONAL
      {
                        ?statement pq:P580 ?startTime;
                        pq:P582 ?endTime.
            }
  
      ### Wikidata way of getting entities labels
      SERVICE wikibase:label { bd:serviceParam wikibase:language "en" }
        }
    ORDER BY DESC(?endTime)
    LIMIT 100
  
```



### Import memberships



```
     SELECT DISTINCT ?person ?organisation ?startYear ?endYear 

    where {
    
         { ?person wdt:P106 wd:Q11063 }   # astronomer
          UNION { ?person wdt:P101 wd:Q333 }   # astronomy
          UNION { ?person wdt:P106 wd:Q169470 } # physicist
          UNION { ?person wdt:P101 wd:Q413 }   # physics

          ?person wdt:P31 wd:Q5 ;
                  wdt:P569 ?birthDate ;

                  # member of
                  p:P463 ?statement.

          FILTER( 1780 < year(?birthDate) && year(?birthDate) < 1981 )
                  
                  ?statement ps:P463 ?organisation.
                
      OPTIONAL
      {
                        ?statement pq:P580 ?startTime;
                        pq:P582 ?endTime.
            }

            BIND(year(?startTime) as ?startYear)
            BIND(year(?endTime) as ?endYear)

    }
    ORDER BY ?person ?organisation

  
```

* Export the result as a CSV file
* Import it into a table called *import_memberships*


### Import organisations

```
SELECT DISTINCT ?organisation (MIN(?orgLabel) as ?org_label) (MAX(?inceptionYear) as ?begin_year) 
WHERE {    
        { ?person wdt:P106 wd:Q11063 }   # astronomer
        UNION { ?person wdt:P101 wd:Q333 }   # astronomy
        UNION { ?person wdt:P106 wd:Q169470 } # physicist
        UNION { ?person wdt:P101 wd:Q413 }   # physics

        ?person wdt:P31 wd:Q5 ;
                wdt:P569 ?birthDate ;

                # member of
                p:P463 ?statement.

        FILTER( 1780 < year(?birthDate) && year(?birthDate) < 1981 )
                
                ?statement ps:P463 ?organisation.

        OPTIONAL
        {
                ?organisation rdfs:label ?orgLabel.
                FILTER (LANG(?orgLabel) IN ('de','en','fr'))
        }

        OPTIONAL {
        ?organisation wdt:P571 ?inceptionDate.
        }
        BIND(year(?inceptionDate) as ?inceptionYear)
        }
        GROUP BY ?organisation
        ORDER BY ?organisation

```

* Export the result as a CSV file
* Import it into a table called *import_organisations*
