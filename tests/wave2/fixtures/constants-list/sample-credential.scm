(import (scheme base) (mendix))
(define n 0)
(for-each (lambda (v) (set! n (+ n 1)) (create-constant! 'MyFirstModule (string->symbol (string-append "Case" (number->string n))) 'String v))
 '("u:Sample-v@host" "https://h/x?password=Sample-v" "https://u:Sam/ple@host/a" "https://:Sample-v@h" "Server=h;Pwd=Sample-v" "https://h/x?api_key=Sample-v" "https://u:/Sample@h"
   "mailto:app@example.com" "app@example.com" "https://example.com/@name" "https://example.com:8443/a" "https://example.com/?page=2" "10:30" "HH:mm" "https://h/x?password="))
(save!)
