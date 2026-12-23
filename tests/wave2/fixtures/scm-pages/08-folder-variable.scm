(define f (create-folder! 'Orders "Main"))
(define fp (create-folder! f "Pages"))
(define fm (create-folder! f "Microflows"))
(create-page! fp 'Line_Edit 'Atlas_Core.PopupLayout
  '(title "Line")
  '(parameter Line Orders.Line)
  (layout-grid 'lineGrid
    (layout-grid-row
      (layout-grid-column 12
        (data-view 'lineDataView (parameter-source "Line" 'Orders.Line)
          (text-box 'textTextBox 'Orders.Line.Text "Text")
          'footer
          (action-button 'deleteLineButton "Delete" (microflow-action 'Orders.ACT_Line_Delete '(Line (page-parameter "Line"))) 'Danger))))))

(create-page! fp 'Order_Edit 'Atlas_Core.Atlas_Default
  '(title "Order")
  '(parameter Order Orders.Order)
