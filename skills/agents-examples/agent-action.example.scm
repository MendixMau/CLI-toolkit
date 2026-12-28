;; agent-action.example.scm: what runs each time a chat user presses Send. Needs domain.example.scm.
;;
;; FIRST CHECK WHETHER YOU NEED IT. ConversationalUI.ChatContext_ChatWithHistory_ActionMicroflow_Agent_Runtime does
;; the same for a chat made with ChatContext_Create_ForAgent. Write your own when the prompt has {{Key}} placeholders
;; (pass the context object in step 9), or when you want the log to say which of the three failures it was.
;; NOT the look-alike AgentCommons.ChatContext_ChatWithHistory_ActionMicroflow_AgentBuilder: it reads a PageHelper that
;; only the agent editor's test page makes.
;;
;; Shown 2026-12-28 on Mendix 11.18 with a real model: ACT_Chat_Send with tools, and the knowledge base variant at the end.
;;
;; ChatContext_Preprocessing takes the system prompt from the chat's own ProviderConfig, so page context appended there
;; (agent-snippet.example.scm) reaches the model. Agent_Call_WithHistory adds the tools, knowledge bases and model of
;; the version in use.

(define chat (or (folder 'Assistant "Chat" #f) (create-folder! 'Assistant "Chat")))

(create-microflow! chat
  '(microflow ACT_Chat_Send (parameter ChatContext ConversationalUI.ChatContext) (returns Boolean)
     (1 call ConversationalUI.ChatContext_Preprocessing (ChatContext "$ChatContext") (result Request))
     (2 decision "$Request != empty" (true 3) (false 13) (caption "Request built?"))
     (3 retrieve Agent (over ChatContext ConversationalUI.ChatContext_Agent))
     (4 decision "$Agent != empty" (true 5) (false 11) (caption "Chat has an agent?"))
     (5 java-action AgentCommons.Agent_Call_WithHistory (Agent "$Agent") (Request "$Request") (OptionalContextObject "empty") (result Response))
     (6 decision "$Response/GenAICommons.Response_Message != empty" (true 7) (false 9) (caption "Answered?"))
     (7 call ConversationalUI.ChatContext_UpdateAssistantResponse (ChatContext "$ChatContext")
        (MessageStatus "ConversationalUI.ENUM_MessageStatus.Success") (Response "$Response"))
     (8 end "true")
     (9 log warning "'Assistant'" "Chat: agent '{1}' gave no answer. The connector's own error is just above this line." "$Agent/Title")
     (10 end "false")
     (11 log warning "'Assistant'" "Chat: this chat has no agent. Create it with ChatContext_Create_ForAgent.")
     (12 end "false")
     (13 log warning "'Assistant'" "Chat: no request could be built from the chat.")
     (14 end "false")))

;; VARIANT, knowledge base only: no agent, no tools, just "chat over these documents". Fewer parts to keep in step.
;; Retrieve DeployedKnowledgeBase, not ConsumedKnowledgeBase: Deployed is the one a request takes.
(create-microflow! chat
  '(microflow ACT_Chat_Send_KnowledgeBase (parameter ChatContext ConversationalUI.ChatContext) (returns Boolean)
     (1 call ConversationalUI.ChatContext_Preprocessing (ChatContext "$ChatContext") (result Request))
     (2 decision "$Request != empty" (true 3) (false 11) (caption "Request built?"))
     (3 retrieve ItemKB (from GenAICommons.DeployedKnowledgeBase) (where "[Name = 'WarehouseAppItemCatalog']") (first))
     (4 decision "$ItemKB != empty" (true 5) (false 6) (caption "Knowledge base there?"))
     (5 call GenAICommons.Request_AddKnowledgeBaseRetrieval (Request "$Request") (MaxNumberOfResults "empty") (MinimumSimilarity "empty")
        (MetadataCollection "empty") (Name "'WarehouseAppItemCatalog'") (Description "'Item catalogue: codes, models, categories, notes.'")
        (DeployedKnowledgeBase "$ItemKB") (DisplayTitle "'Item catalogue'") (IsVisible "true"))
     (6 merge)
     (7 call GenAICommons.ChatCompletions_WithHistory (Request "$Request")
        (DeployedModel "$ChatContext/ConversationalUI.ChatContext_ProviderConfig_Active/ConversationalUI.ProviderConfig/ConversationalUI.ProviderConfig_DeployedModel/GenAICommons.DeployedModel")
        (result Response))
     (8 decision "$Response/GenAICommons.Response_Message != empty" (true 9) (false 12) (caption "Answered?"))
     (9 call ConversationalUI.ChatContext_UpdateAssistantResponse (ChatContext "$ChatContext")
        (MessageStatus "ConversationalUI.ENUM_MessageStatus.Success") (Response "$Response"))
     (10 end "true")
     (11 merge)
     (12 merge)
     (13 log warning "'Assistant'" "Knowledge base chat: no answer. Is a model bound to the chat's ProviderConfig?")
     (14 end "false")))
