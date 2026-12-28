;; tool-read.example.scm: read-only AI tool microflows, the house shape. Needs domain.example.scm.
;;
;; The model sees the tool's name, its Description (in the agent JSON), the parameter names and types, and the String
;; the microflow returns. Nothing of its body, so:
;;   1. No object parameter: a tool call cannot fill one. String, Boolean, Integer, Decimal, DateTime (sent as UNIX
;;      seconds) and an enumeration (its key) work on GenAI Commons 7.5.0. Every parameter is announced as required,
;;      and one the model leaves out arrives empty.
;;   2. Guard every empty parameter with a sentence, never a blank string.
;;   3. Bound every list (amount 10): an unbounded one fills the context window.
;;   4. "No results for X" is a sentence. An empty return is an error here ("Tool microflow returned an empty response").
;;   5. Say WHICH lookup failed. One generic failure makes the model guess the cause and tell the user something wrong.
;;   6. One line per row, fields split by " | ": cheap to read, hard to misread.
;;   7. NO allowed module role on a tool. It runs for the chat user without one (shown), and a role makes it callable
;;      from any browser (CW0114). Info CI8533 "not used anywhere, remove it" shows on every tool, because only the
;;      agent's data names it: do not follow it, and do not fix-all! it.
;; Shown 2026-12-28 on Mendix 11.18: applied, built, and called from the chat panel by a plain user.

(define chat (or (folder 'Assistant "Chat" #f) (create-folder! 'Assistant "Chat")))

(create-microflow! chat
  '(microflow TOOL_SearchLocations (parameter SearchText String) (returns String)
     (note "AI tool: active and inactive locations whose id, name or address holds SearchText, at most 10 lines")
     (1 decision "trim($SearchText) = ''" (true 2) (false 3) (caption "No search text?"))
     (2 end "'Please give a search text.'")
     (3 retrieve Locations (from Stock.Location)
        (where "[contains(LocId, $SearchText) or contains(LocName, $SearchText) or contains(Address, $SearchText)]")
        (range "0" "10") (sort (Stock.Location.LocId Ascending)))
     (4 aggregate Found Count Locations)
     (5 decision "$Found = 0" (true 6) (false 7) (caption "None?"))
     (6 end "'No results for: ' + $SearchText")
     (7 create-variable Result String "''")
     (8 loop Loc (in Locations)
        (9 change-variable Result "$Result + $Loc/LocId + ' | ' + $Loc/LocName + ' | ' + $Loc/Address + (if $Loc/IsActive then '' else ' | closed') + '\n'"))
     (10 end "$Result")))

(create-microflow! chat
  '(microflow TOOL_LookupItemLocation (parameter ItemCode String) (returns String)
     (note "AI tool: where an item is now. Four different sentences, so the model can say what was missing")
     (1 decision "trim($ItemCode) = ''" (true 2) (false 3) (caption "No code?"))
     (2 end "'Please give an item code.'")
     (3 retrieve Item (from Stock.Item) (where "[ItemCode = $ItemCode]") (first))
     (4 decision "$Item = empty" (true 5) (false 6) (caption "No such item?"))
     (5 end "'Item ' + $ItemCode + ' was not found.'")
     (6 retrieve Placement (from Stock.Placement) (where "[Stock.Placement_Item = $Item]") (first)
        (sort (Stock.Placement.PlacedOn Descending)))
     (7 decision "$Placement = empty" (true 8) (false 9) (caption "Never placed?"))
     (8 end "'Item ' + $Item/ItemCode + ' (' + $Item/ModelName + ') has not been placed yet.'")
     (9 retrieve Loc (over Placement Stock.Placement_Location))
     (10 decision "$Loc = empty" (true 11) (false 12) (caption "Location gone?"))
     (11 end "'Item ' + $Item/ItemCode + ' has a placement, but its location no longer exists.'")
     (12 end "$Item/ItemCode + ' | ' + $Item/ModelName + ' | at ' + $Loc/LocName + ' (' + $Loc/LocId + ') | ' + toString($Placement/Status) + ' on ' + formatDateTime($Placement/PlacedOn, 'yyyy-MM-dd')")))
