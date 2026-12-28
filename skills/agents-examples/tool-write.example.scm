;; tool-write.example.scm: an AI tool that changes data. Needs domain.example.scm. The read rules hold, plus:
;;
;;   APPROVAL  In the agent JSON this tool carries "UserAccessApproval": "UserConfirmationRequired". HiddenForUser on
;;             a write tool lets the model change data with nobody asked. And no allowed module role: a role lets a
;;             browser call the flow directly, past the confirmation.
;;   ACCESS    A tool runs outside entity access: a chat user who may only READ placements could still move items. So the
;;             first step asks whether THIS user may, and refuses when not. The example takes the user role
;;             Administrator; in your app name the role that moves items, or compare the owner. The prompt and the
;;             confirmation are no access rule: a user can ask for anything, and confirm it.
;;   AUDIT     Every branch writes a MoveLog row, refusals too, with the user's name. Without one, a real change and an
;;             invented one look the same a week later.
;;   CARD      The stock card (Conversational UI 7.5.0) shows the tool's DisplayTitle and DisplayDescription and
;;             nothing else: NOT which item goes where. So the system prompt makes the model say that first, in words.
;;   DISPLAY   ItemName and TargetLocName are only for a card of your own that shows the values; the flow never reads
;;             them. Say so in the tool's Description ("display only, pass '' when unknown"), or the model invents them.
;;             With the stock card you can leave both out.
;; Shown 2026-12-28 on Mendix 11.18: the card, Confirm, the changed placement and its MoveLog row.
;; The ACCESS step came after that run: shown apart from the chat, with the tool called from a button by both kinds of user.

(define chat (or (folder 'Assistant "Chat" #f) (create-folder! 'Assistant "Chat")))

(create-microflow! chat
  '(microflow SUB_MoveLog_Write (parameter ItemCode String) (parameter FromLocId String) (parameter ToLocId String) (parameter Outcome String)
     (1 create MoveLog Stock.MoveLog (set Stock.MoveLog.OccurredOn "[%CurrentDateTime%]") (set Stock.MoveLog.UserName "$currentUser/Name") (set Stock.MoveLog.ItemCode "$ItemCode")
        (set Stock.MoveLog.FromLocId "$FromLocId") (set Stock.MoveLog.ToLocId "$ToLocId") (set Stock.MoveLog.Outcome "$Outcome") (commit))
     (2 end)))

(create-microflow! chat
  '(microflow TOOL_MoveItem (parameter ItemCode String) (parameter TargetLocId String) (parameter ItemName String) (parameter TargetLocName String) (returns String)
     (note "AI tool that WRITES: moves an item to a location. ItemName and TargetLocName are for display only")
     (1 retrieve Mover (from System.User) (where "[id = '[%CurrentUser%]' and System.UserRoles = '[%UserRole_Administrator%]']") (first))
     (2 decision "$Mover = empty" (true 3) (false 5) (caption "May not move items?"))
     (3 call Assistant.SUB_MoveLog_Write (ItemCode "$ItemCode") (FromLocId "''") (ToLocId "$TargetLocId") (Outcome "'refused: user may not move items'"))
     (4 end "'This user is not allowed to move items. Nothing was moved.'")
     (5 decision "trim($ItemCode) = '' or trim($TargetLocId) = ''" (true 6) (false 8) (caption "Something missing?"))
     (6 call Assistant.SUB_MoveLog_Write (ItemCode "$ItemCode") (FromLocId "''") (ToLocId "$TargetLocId") (Outcome "'refused: item code or location id missing'"))
     (7 end "'Please give both an item code and a location id. Nothing was moved.'")
     (8 retrieve Item (from Stock.Item) (where "[ItemCode = $ItemCode]") (first))
     (9 decision "$Item = empty" (true 10) (false 12) (caption "No such item?"))
     (10 call Assistant.SUB_MoveLog_Write (ItemCode "$ItemCode") (FromLocId "''") (ToLocId "$TargetLocId") (Outcome "'refused: item not found'"))
     (11 end "'Item ' + $ItemCode + ' was not found. Nothing was moved.'")
     (12 retrieve Target (from Stock.Location) (where "[LocId = $TargetLocId]") (first))
     (13 decision "$Target = empty" (true 14) (false 16) (caption "No such location?"))
     (14 call Assistant.SUB_MoveLog_Write (ItemCode "$ItemCode") (FromLocId "''") (ToLocId "$TargetLocId") (Outcome "'refused: location not found'"))
     (15 end "'Location ' + $TargetLocId + ' was not found. Nothing was moved.'")
     (16 retrieve Placement (from Stock.Placement) (where "[Stock.Placement_Item = $Item]") (first) (sort (Stock.Placement.PlacedOn Descending)))
     (17 create-variable FromLocId String "''")
     (18 decision "$Placement = empty" (true 19) (false 21) (caption "Never placed?"))
     (19 create NewPlacement Stock.Placement (set Stock.Placement.Status "Stock.ENUM_PlacementStatus.Placed") (set Stock.Placement.PlacedOn "[%CurrentDateTime%]")
         (set Stock.Placement_Item "$Item") (set Stock.Placement_Location "$Target") (commit))
     (20 change-variable FromLocId "''" (goto 26))
     (21 retrieve From (over Placement Stock.Placement_Location))
     (22 decision "$From = empty" (true 24) (false 23) (caption "Old location gone?"))
     (23 change-variable FromLocId "$From/LocId")
     (24 merge)
     (25 change Placement (set Stock.Placement.Status "Stock.ENUM_PlacementStatus.Moved") (set Stock.Placement.PlacedOn "[%CurrentDateTime%]")
         (set Stock.Placement_Location "$Target") (commit) (refresh))
     (26 merge)
     (27 call Assistant.SUB_MoveLog_Write (ItemCode "$ItemCode") (FromLocId "$FromLocId") (ToLocId "$Target/LocId") (Outcome "'moved'"))
     (28 end "'Moved ' + $Item/ItemCode + ' (' + $Item/ModelName + ') to ' + $Target/LocName + ' (' + $Target/LocId + ').'")))
