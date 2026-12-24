(if (not (exists? 'Core.JA_DemoPassword)) (create-java-action! (fld 'Core "Foundation") '(java-action Core.JA_DemoPassword (parameters) (returns String))))
