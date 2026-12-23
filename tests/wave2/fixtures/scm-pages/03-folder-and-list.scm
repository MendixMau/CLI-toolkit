(create-page! (folder 'MasterData "CostCenters/Pages") 'CostCenter_NewEdit 'Atlas_Core.PopupLayout
  '(title "Cost centre")
  '(parameter CostCenter MasterData.CostCenter)
  (layout-grid 'ccGrid
    (layout-grid-row
      (layout-grid-column 12
        (data-view 'costCenterDataView (parameter-source "CostCenter" 'MasterData.CostCenter)
          (text-box 'codeTextBox 'MasterData.CostCenter.Code)
          (text-box 'nameTextBox 'MasterData.CostCenter.Name)
          (radio-buttons 'activeRadio 'MasterData.CostCenter.IsActive)
          'footer
          (action-button 'saveButton "Save" (microflow-action 'MasterData.ACT_CostCenter_Save '(CostCenter (page-parameter "CostCenter"))) 'Primary)
          (action-button 'cancelButton "Cancel" (cancel-action)))))))
(allow-page! 'MasterData.CostCenter_NewEdit 'MasterData.Admin)
(create-list-page! 'MasterData.CostCenter 'Atlas_Core.Atlas_Default
  '(name CostCenter_Overview) '(title "Cost centres")
  '(attributes Code Name IsActive)
  '(edit-page MasterData.CostCenter_NewEdit)
  '(empty-message "No cost centres yet. Add the first one with New."))
