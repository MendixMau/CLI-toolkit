(create-page! (folder 'Catalog "Items/Pages") 'Item_Edit 'Atlas_Core.PopupLayout
  '(title "Item")
  '(parameter Item Catalog.Item)
  (layout-grid 'itemGrid
    (layout-grid-row
      (layout-grid-column 12
        (data-view 'itemDataView (parameter-source "Item" 'Catalog.Item)
          (text-box 'nameTextBox 'Catalog.Item.Name)
          'footer
          (action-button 'saveButton "Save" (microflow-action 'Catalog.ACT_Item_Save '(Item (page-parameter "Item"))) 'Primary)
          (action-button 'cancelButton "Cancel" (cancel-action)))))))
(allow-page! 'Catalog.Item_Edit 'Catalog.Admin)
(create-list-page! 'Catalog.Item 'Atlas_Core.Atlas_Default
  '(name Item_Overview) '(title "Items")
  '(attributes Name)
  '(edit-page Catalog.Item_Edit)
  '(empty-message "Nothing here yet."))
