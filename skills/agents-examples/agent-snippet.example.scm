;; agent-snippet.example.scm: the copilot side panel, its data source, and a page that holds it at 8 / 4.
;; Needs domain.example.scm, agent-action.example.scm and the classes in copilot.example.scss.
;;
;;   .copilot
;;     .c-head    yours: badge, title, subtitle
;;     .c-body    yours: the frame
;;       data view > ConversationalUI.Snippet_ChatContext_ConversationalUI_Bubbles   theirs: messages AND the input bar
;;
;;   1. No .c-foot: that snippet brings its own input bar. Build one from the wireframe and the page has two.
;;   2. chat-dataview--display-contents on the data view: its own wrapper div otherwise breaks the flex chain.
;;   3. flex:1;min-height:0 on .c-body: without min-height:0 the page scrolls instead of the panel. And a HEIGHT on
;;      .copilot (the scss has one): without it the message list is 0 px high and nobody can press Confirm.
;;   4. Starters come from the data source (SuggestedUserPrompt_Create), so each page has its own. Hard-coded chips
;;      never change and do nothing when pressed.
;;   5. PAGE CONTEXT goes into this chat's ProviderConfig prompt. Not into the agent (every chat shares it), not into a
;;      message with role system (the model service refuses the request), not into an uncommitted message (never sent).
;;   6. ONLY AN ID in that prompt, and only when it looks like one (isMatch). A name or a note is typed by somebody, and
;;      in the system prompt the model takes it as an instruction. The model gets the rest from a tool.
;; Shown 2026-12-28 on Mendix 11.18, as a plain user: starters, subtitle, an answer, the context in the request.
;; Point 6 came after the run with a real model, whose prompt also held the item's name. NOT RUN with a real model since.

(define chat (or (folder 'Assistant "Chat" #f) (create-folder! 'Assistant "Chat")))

(create-microflow! chat
  '(microflow DS_ChatContext_Create (parameter Item Stock.Item) (returns ConversationalUI.ChatContext)
     (1 retrieve Agent (from AgentCommons.Agent) (where "[Title = 'Stock Copilot']") (first))
     (2 decision "$Agent != empty" (true 3) (false 13) (caption "Agent imported?"))
     (3 java-action AgentCommons.ChatContext_Create_ForAgent (Agent "$Agent") (ActionMicroflow (microflow Assistant.ACT_Chat_Send))
        (ContextObject "empty") (OverwritingDeployedModel "empty") (result ChatContext))
     (4 decision "$ChatContext != empty" (true 5) (false 11) (caption "Chat made?"))
     (5 retrieve ProviderConfig (over ChatContext ConversationalUI.ChatContext_ProviderConfig_Active))
     (6 change ProviderConfig (set ConversationalUI.ProviderConfig.SystemPrompt
          "$ProviderConfig/SystemPrompt + (if isMatch($Item/ItemCode, '^[A-Z]{2}-[0-9]{4}$') then '\n\nThe user has the item with code ' + $Item/ItemCode + ' open. \"this item\" means that one.' else '')") (commit))
     (7 call ConversationalUI.SuggestedUserPrompt_Create (ChatContext "$ChatContext") (Content "'Where is this item?'"))
     (8 call ConversationalUI.SuggestedUserPrompt_Create (ChatContext "$ChatContext") (Content "'Which locations are in the north?'"))
     (9 commit ChatContext)   ; not ChatContext_Commit: that one refreshes, which a data source may not (CW0040)
     (10 end "$ChatContext")
     (11 log warning "'Assistant'" "Chat panel: agent 'Stock Copilot' has no model on its version in use. Bind one on the Agents page.")
     (12 end "empty")
     (13 log warning "'Assistant'" "Chat panel: no agent 'Stock Copilot'. Import catalog-copilot.agent.json.")
     (14 end "empty")))

(create-snippet! 'Assistant
  '(snippet SNIP_Copilot (parameter Item Stock.Item)
     (container copilotPanel
       (container copilotHead
         (container copilotBadge (dynamic-text copilotBadgeText "S") (class "k"))
         (container copilotTitle
           (dynamic-text copilotTitleText "Stock Copilot")
           (container copilotSubtitle (dynamic-text copilotSubtitleText "About {1}" (expression "$Item/ItemCode")) (class "t-sub"))
           (class "t"))
         (class "c-head"))
       (container copilotBody
         (data-view chatDataView (microflow-source Assistant.DS_ChatContext_Create (Item (snippet-parameter Item)))
           (snippet-call chatBubbles ConversationalUI.Snippet_ChatContext_ConversationalUI_Bubbles)
           (class "chat-dataview--display-contents"))
         (class "c-body") (style "flex:1;min-height:0"))
       (class "copilot"))))

(create-page! 'Assistant
  '(page Item_View (layout Atlas_Core.Atlas_Default) (parameter Item Stock.Item) (title "Item")
     (placeholder Main
       (layout-grid itemGrid
         (layout-grid-row
           (layout-grid-column 8
             (data-view itemDataView (parameter-source Item Stock.Item)
               (dynamic-text itemHeading "{1}" Stock.Item.ItemCode h2)
               (dynamic-text itemModel "{1}" Stock.Item.ModelName)))
           (layout-grid-column 4
             (snippet-call copilotCall Assistant.SNIP_Copilot (Item (page-parameter Item)))))))))

(create-page! 'Assistant
  '(page Item_Overview (layout Atlas_Core.Atlas_Default) (title "Items")
     (placeholder Main
       (dynamic-text overviewHeading "Items" h2)
       (list-view itemList (database-source Stock.Item (sort Stock.Item.ItemCode))
         (dynamic-text itemRow "{1}, {2}" Stock.Item.ItemCode Stock.Item.ModelName)
         (action-button openItem "Open" (show-page-action Assistant.Item_View (Item (list-row itemList))) default)))))

(allow! 'Assistant.DS_ChatContext_Create '(Assistant.User))
(for-each (lambda (p) (allow! p '(Assistant.User))) '(Assistant.Item_View Assistant.Item_Overview))
(add-menu-item! 'Responsive "Items" 'Assistant.Item_Overview)
