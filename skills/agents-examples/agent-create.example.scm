;; agent-create.example.scm: put an agent in the app with nobody clicking. Agent Commons 4.5.0 and later (older ones have
;; only the Import button). Needs domain.example.scm.
;;
;; The agent's JSON file in git is the source. This constant carries its text into the app; make the literal with
;;   jq -Rs . resources/agents/catalog-copilot.agent.json
;; and paste it as the default (it is a string literal Scheme reads as is). Never put a key in it.
;;
;; A file with a changed prompt and the SAME version UUID changes nothing. Give it a new version: own UUID, next
;; VersionNumber, new tool UUIDs, Version_InUse pointing at it. Both shown 2026-12-28 on Mendix 11.18, model bound.
;;
;; To bind the model as well, add this to the version in the JSON; the names are those of the DeployedModel row:
;;   "DeployedModel": {"Architecture": "<Architecture>", "Model": "<Model>"}
;; Copy both values from the model's own row: (app-query "SELECT m.Architecture, m.Model FROM GenAICommons.DeployedModel AS m").
;; The Configuration row has an Architecture too, with another value: that one finds no model.
;; No such row: the agent is made without a model, and says so in the log.

(define agents (create-folder! 'Assistant "Agents"))
(create-constant! agents 'CopilotAgentJson 'String "")

(create-microflow! agents
  '(microflow SUB_Agent_Load (parameter Json String) (returns Boolean)
     (note "Makes the agent, or adds the versions the file has and the app has not. A version that is there already is left alone")
     (1 decision "trim($Json) = ''" (true 2) (false 4) (caption "Nothing given?"))
     (2 log warning "'Assistant'" "Agent load: the constant is empty, no agent made.")
     (3 end "false")
     (4 call AgentCommons.Agent_ImportFromString (Json "$Json") (result Agent))
     (5 decision "$Agent = empty" (true 6) (false 8) (caption "Not read?"))
     (6 log error "'Assistant'" "Agent load: the JSON was not read. The Agent Commons error is just above this line.")
     (7 end "false")
     (8 call AgentCommons.Agent_Commit (Agent "$Agent"))
     (9 retrieve Version (over Agent AgentCommons.Agent_Version_InUse))
     (10 decision "$Version != empty" (true 11) (false 16) (caption "Version in use?"))
     (11 call AgentCommons.Version_GetDeployedModel (Version "$Version") (result DeployedModel))
     (12 decision "$DeployedModel != empty" (true 13) (false 14) (caption "Model bound?"))
     (13 end "true")
     (14 log warning "'Assistant'" "Agent load: '{1}' v{2} has no model. Bind one on the Agents page." "$Agent/Title" "toString($Version/VersionNumber)")
     (15 end "false")
     (16 log warning "'Assistant'" "Agent load: '{1}' has no version in use. Version_InUse.UUID in the file matches no version." "$Agent/Title")
     (17 end "false")))

;; Call this from the app's after-startup microflow. It answers true either way: a missing agent must not stop the app.
(create-microflow! agents
  '(microflow ASU_Agents_Load (returns Boolean)
     (1 call Assistant.SUB_Agent_Load (Json "@Assistant.CopilotAgentJson"))
     (2 end "true")))
