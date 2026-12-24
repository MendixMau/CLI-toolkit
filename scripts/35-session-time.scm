(import (scheme base) (mendix))
;; development runtime: an idle session ends after 3 minutes, as in the delivered app (run/start.sh); 60 seconds is shorter than the
;; client's own sign of life, so an open page lost its session
(for-each (lambda (s) (if (equal? (property s 'name) "SessionTimeout") (set-properties! s '((value "180000")))))
  (select (unit 'ProjectSettings) (selector Settings$ProjectSettings (descendant Settings$CustomSetting))))
(map (lambda (s) (list (property s 'name) (property s 'value))) (filter (lambda (s) (equal? (property s 'name) "SessionTimeout")) (select (unit 'ProjectSettings) (selector Settings$ProjectSettings (descendant Settings$CustomSetting)))))
