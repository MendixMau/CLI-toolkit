;; domain.example.scm: the invented warehouse the other examples in this folder read and write.
;;
;; Apply this one first; then tool-read, tool-write, agent-action, agent-snippet, kb-load and agent-create, in that
;; order. single-call.example.scm stands on its own (its own Booking module). In a real app you skip this file and
;; put your own entities where the examples say Stock.
;;
;; HOW TO APPLY any .scm file here, with the project's MCP server running:
;;   python3 bin/mcp-call.py apply --file <file>        then:  python3 bin/mcp-call.py apply '(save!)'
;; The build-ready gate refuses this until the project has a plan, or is declared a small app. Do that first (mendix-agent-setup.md).
;;
;; The two user roles named here exist in a blank app; in yours, name the roles that chat. A user who chats needs
;; GenAICommons.User, ConversationalUI.User and the connector's User role, or the panel stays empty for everyone
;; who is not an administrator. The connector here is Mendix Cloud GenAI; with another one, name ITS roles instead (OpenAI
;; Connector: OpenAIConnector.User and .Administrator). A role of a module that is not installed stops the script (MML5014).
;; AgentCommons.AgentAdmin opens the Agents page (import, model binding).

(create-module! 'Stock)
(create-module! 'Assistant)
(add-module-role! 'Stock.User "")
(add-module-role! 'Assistant.User "")
(add-module-roles! 'User
  '(Stock.User Assistant.User GenAICommons.User ConversationalUI.User MxGenAIConnector.User))
(add-module-roles! 'Administrator
  '(Stock.User Assistant.User GenAICommons.User GenAICommons.Administrator ConversationalUI.User AgentCommons.AgentAdmin
    MCPClient.Administrator MxGenAIConnector.Administrator))

(add-domain! '(domain Stock
  (entities
    (Item (attributes (ItemCode String 20) (ModelName String 100) (Category Enumeration Stock.ENUM_ItemCategory)
                      (Version String 20) (Notes String 0) (IsActive Boolean (default "true"))))
    (Location (attributes (LocId String 20) (LocName String 100) (Address String 200) (IsActive Boolean (default "true"))))
    (Placement (attributes (Status Enumeration Stock.ENUM_PlacementStatus) (PlacedOn DateTime)))
    (MoveLog (attributes (OccurredOn DateTime) (UserName String 0) (ItemCode String 0) (FromLocId String 0) (ToLocId String 0) (Outcome String 200))))
  (associations
    (Placement_Item Stock.Placement Stock.Item)
    (Placement_Location Stock.Placement Stock.Location))
  (enumerations
    (ENUM_ItemCategory (Scanner "Scanner") (Printer "Printer") (Trolley "Trolley"))
    (ENUM_PlacementStatus (Placed "Placed") (Moved "Moved")))))

;; The tools run without entity access, so these grants are for the app's own pages. Leave out what users may not see
;; there, and remember that a tool still returns it: what a tool shows and changes is its own access rule.
;; Read-only for everyone who chats: who may MOVE an item is checked inside TOOL_MoveItem, not here.
;; MoveLog's texts have no length limit: the model fills them, and a too long one would stop the log row.
(for-each (lambda (e) (grant! e 'Stock.User 'read-only)) '(Stock.Item Stock.Location Stock.Placement Stock.MoveLog))
