public class CreateInvoiceQueueable implements Queueable {
    public List<String> dpPaymentTermIdList;
    public List<CreateInvoiceController.OtherChargeWrapper> otherChargeWrapperList;
    
    public CreateInvoiceQueueable(List<String> downPaymentTermIdList,List<CreateInvoiceController.OtherChargeWrapper> ocWrapperList) {
        this.dpPaymentTermIdList = downPaymentTermIdList;
        this.otherChargeWrapperList = ocWrapperList;
    }

    public void execute(QueueableContext context) {
        system.debug('dpPaymentTermIdList>>'+dpPaymentTermIdList);
        system.debug('otherChargeWrapperList>>'+otherChargeWrapperList);
        if(dpPaymentTermIdList != null && dpPaymentTermIdList.size() > 0) {
            system.debug('dpPaymentTermIdList>>'+dpPaymentTermIdList);
            CreateInvoiceController.byPassQuery = true;
            CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(dpPaymentTermIdList, true);
        }
        else if(otherChargeWrapperList != null && otherChargeWrapperList.size() > 0) {
            system.debug('otherChargeWrapperList>>'+otherChargeWrapperList);
            CreateInvoiceController.invoiceCreationForOtherCharges(otherChargeWrapperList);
        }
    }
}