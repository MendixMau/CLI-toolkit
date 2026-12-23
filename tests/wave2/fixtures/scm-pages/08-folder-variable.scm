(define f (create-folder! 'PurchaseRequests "Requests"))
(define fp (create-folder! f "Pages"))
(define fm (create-folder! f "Microflows"))
(create-page! fp 'LineItem_NewEdit 'Atlas_Core.PopupLayout
  '(title "Line item")
  '(parameter LineItem PurchaseRequests.LineItem)
  (layout-grid 'lineGrid
    (layout-grid-row
      (layout-grid-column 12
        (data-view 'lineItemDataView (parameter-source "LineItem" 'PurchaseRequests.LineItem)
          (text-box 'descriptionTextBox 'PurchaseRequests.LineItem.Description "Description")
          (radio-buttons 'categoryRadio 'PurchaseRequests.LineItem.Category)
          (text-box 'quantityTextBox 'PurchaseRequests.LineItem.Quantity "Quantity")
          (text-box 'unitPriceTextBox 'PurchaseRequests.LineItem.UnitPrice "Unit price (EUR)")
          'footer
          (action-button 'saveLineButton "Save" (microflow-action 'PurchaseRequests.ACT_LineItem_Save '(LineItem (page-parameter "LineItem"))) 'Primary)
          (action-button 'deleteLineButton "Delete" (microflow-action 'PurchaseRequests.ACT_LineItem_Delete '(LineItem (page-parameter "LineItem"))) 'Danger)
          (action-button 'cancelLineButton "Cancel" (cancel-action)))))))

(create-page! fp 'PurchaseRequest_NewEdit 'Atlas_Core.Atlas_Default
  '(title "Purchase request")
  '(parameter PurchaseRequest PurchaseRequests.PurchaseRequest)
