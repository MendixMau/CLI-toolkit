;; single-call.example.scm: a microflow asks an agent one question and has an honest answer when the agent does not reply.
;; Pairs with single-call.agent.json. Stands on its own (module Booking).
;;
;;   1. AgentQuestion: a non-persistent object whose attributes are named like the agent's Variables. The agent JSON
;;      names it in "Entity", and the version's UserPrompt reads it through {{Key}}.
;;   2. SUB_Agent_Answer: call, read the text, FALSE on every failure path (the call fails, no answer, blank answer),
;;      each with its own log line.
;;   3. SUB_Advisor_Answer: starts as the computed answer, labelled as such; the model's text replaces it only when it
;;      really came. The stored IsAIGenerated and LabelText say which one the user reads. A fallback that looks
;;      like an AI answer is the false green this shape prevents.
;;   4. SUB_Advisor_Ask looks the agent up and calls 3. Split on purpose: TEST_Advisor_Fallback passes no agent, so it
;;      gives the same result in every database and never calls (or pays for) a model.
;; Shown 2026-12-28 on Mendix 11.18 with a stand-in model service: a good answer, a 400 and a blank answer, each labelled.
;; Never test the model's sentence: it differs per run. Check the facts it must hold, plus IsAIGenerated.

(create-module! 'Booking)
(add-module-role! 'Booking.Officer "")
(add-module-roles! 'User '(Booking.Officer))
(add-domain! '(domain Booking
  (entities
    (BookingRequest (attributes (RequestNumber String 50) (Budget Decimal) (Price Decimal)))
    (AdvisorAnswer (attributes (Question String 0) (Headline String 0) (Text String 0) (IsAIGenerated Boolean (default "false")) (LabelText String 200)))
    (AgentQuestion (attributes (RequestNumber String 50) (Facts String 0) (Question String 0)) (persistable #f)))
  (associations (AdvisorAnswer_BookingRequest Booking.AdvisorAnswer Booking.BookingRequest))))
(for-each (lambda (e) (grant! e 'Booking.Officer 'read-only)) '(Booking.BookingRequest Booking.AdvisorAnswer Booking.AgentQuestion))

;; The app computes what is true; every line ends in its source, and the agent is told to keep the markers.
(create-microflow! 'Booking
  '(microflow SUB_Advisor_Facts (parameter BookingRequest Booking.BookingRequest) (returns String)
     (1 end "'Price: ' + toString($BookingRequest/Price) + ' [ERP]\n' + 'Budget: ' + toString($BookingRequest/Budget) + ' [BUDGET]\n' + 'Over budget: ' + (if $BookingRequest/Price > $BookingRequest/Budget then 'yes, by ' + toString($BookingRequest/Price - $BookingRequest/Budget) else 'no') + ' [BUDGET]'")))

(create-microflow! 'Booking
  '(microflow SUB_Agent_Answer (parameter AdvisorAnswer Booking.AdvisorAnswer) (parameter Agent AgentCommons.Agent)
     (parameter RequestNumber String) (parameter Facts String) (returns Boolean)
     (note "Puts the model's answer in AdvisorAnswer: first line is Headline, the rest is Text. False: the caller answers without the model")
     (1 create AgentQuestion Booking.AgentQuestion (set Booking.AgentQuestion.RequestNumber "$RequestNumber")
        (set Booking.AgentQuestion.Facts "$Facts") (set Booking.AgentQuestion.Question "$AdvisorAnswer/Question"))
     (2 java-action AgentCommons.Agent_Call_WithoutHistory (Agent "$Agent") (OptionalContextObject "$AgentQuestion")
        (OptionalRequest "empty") (OptionalFileCollection "empty") (result Response) (on-error custom-without-roll-back 10))
     (3 decision "$Response != empty" (true 4) (false 12) (caption "Any response?"))
     (4 call GenAICommons.Response_GetModelResponseString (Response "$Response") (result Answer))
     (5 create-variable Clean String "trim($Answer)")
     (6 decision "$Clean != ''" (true 7) (false 14) (caption "Any text?"))
     (7 create-variable LineEnd Integer "find($Clean, '\n')")
     (8 change AdvisorAnswer (set Booking.AdvisorAnswer.Headline "if $LineEnd > 0 then trim(substring($Clean, 0, $LineEnd)) else $Clean")
        (set Booking.AdvisorAnswer.Text "if $LineEnd > 0 then trim(substring($Clean, $LineEnd + 1)) else ''")
        (set Booking.AdvisorAnswer.IsAIGenerated "true") (set Booking.AdvisorAnswer.LabelText "'AI answer, ' + $Agent/Title"))
     (9 end "true")
     (10 log warning "'Booking'" "Advisor: the call failed: {1}" "$latestError/Message")
     (11 end "false")
     (12 log warning "'Booking'" "Advisor: no response. Is a model bound to the version in use? The connector's own error is just above this line.")
     (13 end "false")
     (14 log warning "'Booking'" "Advisor: the model answered with blank text.")
     (15 end "false")))

(create-microflow! 'Booking
  '(microflow SUB_Advisor_Answer (parameter BookingRequest Booking.BookingRequest) (parameter Question String)
     (parameter Agent AgentCommons.Agent) (returns Booking.AdvisorAnswer)
     (1 call Booking.SUB_Advisor_Facts (BookingRequest "$BookingRequest") (result Facts))
     (2 create AdvisorAnswer Booking.AdvisorAnswer (set Booking.AdvisorAnswer.Question "$Question")
        (set Booking.AdvisorAnswer.Headline "'The facts for ' + $BookingRequest/RequestNumber") (set Booking.AdvisorAnswer.Text "$Facts")
        (set Booking.AdvisorAnswer.IsAIGenerated "false") (set Booking.AdvisorAnswer.LabelText "'Computed answer, no language model'")
        (set Booking.AdvisorAnswer_BookingRequest "$BookingRequest"))
     (3 decision "$Agent != empty" (true 4) (false 7) (caption "Agent imported?"))
     (4 call Booking.SUB_Agent_Answer (AdvisorAnswer "$AdvisorAnswer") (Agent "$Agent") (RequestNumber "$BookingRequest/RequestNumber") (Facts "$Facts") (result Answered))
     (5 decision "$Answered" (true 7) (false 6) (caption "Model answered?"))
     (6 change AdvisorAnswer (set Booking.AdvisorAnswer.LabelText "'Computed answer: the agent did not answer'"))
     (7 merge)
     (8 commit AdvisorAnswer)
     (9 end "$AdvisorAnswer")))

(create-microflow! 'Booking
  '(microflow SUB_Advisor_Ask (parameter BookingRequest Booking.BookingRequest) (parameter Question String) (returns Booking.AdvisorAnswer)
     (1 retrieve Agent (from AgentCommons.Agent) (where "[Title = 'Booking Request Advisor']") (first))
     (2 call Booking.SUB_Advisor_Answer (BookingRequest "$BookingRequest") (Question "$Question") (Agent "$Agent") (result AdvisorAnswer))
     (3 end "$AdvisorAnswer")))

(create-microflow! 'Booking
  '(testflow TEST_Advisor_Fallback
     (1 create BookingRequest Booking.BookingRequest (set Booking.BookingRequest.RequestNumber "'BR-1'") (set Booking.BookingRequest.Price "120") (set Booking.BookingRequest.Budget "100") (commit))
     (2 call Booking.SUB_Advisor_Answer (BookingRequest "$BookingRequest") (Question "'Is this over budget?'") (Agent "empty") (result AdvisorAnswer))
     (3 assert "$AdvisorAnswer/IsAIGenerated = false" "the fallback claims to be the model")
     (4 assert "$AdvisorAnswer/LabelText = 'Computed answer, no language model'" "label is {1}" "$AdvisorAnswer/LabelText")
     (5 assert "contains($AdvisorAnswer/Text, 'Over budget: yes, by 20')" "facts are {1}" "$AdvisorAnswer/Text")
     (6 delete AdvisorAnswer)   ; a testflow's commits stay in the database
     (7 delete BookingRequest)
     (8 end)))
