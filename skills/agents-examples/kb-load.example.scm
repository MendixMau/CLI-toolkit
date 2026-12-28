;; kb-load.example.scm: load a knowledge base, one item per chunk, with metadata to filter on. Needs domain.example.scm
;; and a Mendix Cloud knowledge base resource (its key is imported on the GenAI Resources page).
;;
;; Three failures this shape avoids. All three were silent: the button reported success and the base stayed empty.
;;   1. ChunkCollection_AddChunk makes a plain Chunk, and retrieval skips those. Use
;;      ChunkCollection_AddKnowledgeBaseChunk.
;;   2. Embed_Replace replaces per object and needs the MxObject on every chunk. With it, a second run replaces
;;      instead of doubling the catalogue.
;;   3. The service refuses metadata whose value is empty (400 "must not be empty"), and one empty value fails that
;;      whole chunk. Guard every optional value, as in step 11.
;; Shown 2026-12-28 on Mendix 11.18 with a real knowledge base: four rows loaded, and a question answered from the right one.
;; Changed after that run: only the collection's name (it had another one). NOT RUN again under this name.
;; Without a resource it answers false with its log line. The three failures come from earlier field runs.
;; GIVE IT A FEW MINUTES: "loaded" comes before the rows can be found. A search right after the load found nothing, the same
;; one a little later was right.
;; THE NAME: one knowledge base resource can serve several apps, and Embed_Replace works on whatever collection has the name.
;; Look at the collections that are there first (GenAI Resources, tab Knowledge bases), and put your app's name in yours.
;; The name is also in ACT_Chat_Send_KnowledgeBase (agent-action.example.scm).
;; WHO MAY READ IT: a knowledge base has no access per user. Every chunk can reach everyone who can chat, so load only what
;; all of them may read (here: Stock.User reads every item), or make one base per audience.
;; An empty part in the chunk text (" | Notes: " and nothing after it) is no error, only noise in the search.

(define kb (create-folder! 'Assistant "KnowledgeBase"))

(create-microflow! kb
  '(microflow ACT_ItemCatalog_Load (returns Boolean)
     (note "Loads every item into the WarehouseAppItemCatalog collection. Safe to run again: Embed_Replace replaces per item")
     (1 retrieve KBResource (from MxGenAIConnector.MxCloudKnowledgeBaseResource) (first))
     (2 decision "$KBResource != empty" (true 3) (false 23) (caption "Resource configured?"))
     (3 retrieve ItemList (from Stock.Item))
     (4 decision "$ItemList != empty" (true 5) (false 25) (caption "Items to load?"))
     (5 call GenAICommons.ChunkCollection_Create (result ChunkCollection))
     (6 loop Item (in ItemList)
        (7 create-variable ChunkText String "'Item code: ' + $Item/ItemCode + ' | Model: ' + $Item/ModelName + ' | Category: ' + getCaption($Item/Category) + (if trim($Item/Version) != '' then ' | Version: ' + $Item/Version else '') + (if trim($Item/Notes) != '' then ' | Notes: ' + $Item/Notes else '')")
        (8 create Metadata GenAICommons.MetadataCollection)
        (9 call GenAICommons.MetadataCollection_AddMetadata (Key "'active'") (Value "toString($Item/IsActive)") (MetadataCollection "$Metadata"))
        (10 decision "trim($Item/Version) != ''" (true 11) (false 12) (caption "Has a version?"))
        (11 call GenAICommons.MetadataCollection_AddMetadata (Key "'version'") (Value "$Item/Version") (MetadataCollection "$Metadata"))
        (12 merge)
        (13 java-action GenAICommons.ChunkCollection_AddKnowledgeBaseChunk (ChunkCollection "$ChunkCollection") (InputText "$ChunkText")
            (HumanReadableID "$Item/ItemCode") (MxObject "$Item") (MetadataCollection "$Metadata")))
     (14 call MxGenAIConnector.Collection_GetCreate (MxCloudKnowledgeBaseResource "$KBResource") (CollectionName "'WarehouseAppItemCatalog'") (result Collection))
     (15 decision "$Collection != empty" (true 16) (false 21) (caption "Collection there?"))
     (16 call MxGenAIConnector.ChunkCollection_Embed_Replace (ChunkCollection "$ChunkCollection") (DeployedKnowledgeBase "$Collection") (result Loaded))
     (17 decision "$Loaded" (true 18) (false 19) (caption "Loaded?"))
     (18 end "true")
     (19 log error "'Assistant'" "ItemCatalog: Embed_Replace answered false. The connector's own error is just above this line.")
     (20 end "false")
     (21 log error "'Assistant'" "ItemCatalog: the collection could not be read or made.")
     (22 end "false")
     (23 log error "'Assistant'" "ItemCatalog: no knowledge base resource. Import its key on the GenAI Resources page first.")
     (24 end "false")
     (25 log warning "'Assistant'" "ItemCatalog: no items, nothing loaded.")
     (26 end "false")))
