(import (scheme base) (mendix))
(create-java-action! (folder 'Blog "Java") '(java-action Blog.CopyContents (parameters (File (Object System.FileDocument)) (Target (Object System.FileDocument))) (returns Boolean)))
(transform! 'Blog.CopyContents (lambda (x) (with x 'documentation "Copies the contents of a file document; there is no activity for it.")))
