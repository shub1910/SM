public class GenerateSOController {
    public Sales_Offer__c so { get; set; }
    public Payment_Line_Item__c dpPayment { get; set; }
    public List<Payment_Line_Item__c> allPayments { get; set; }
    public Date todayDate { get; set; }
    public String todayDateTime { get; set; }
    public String createdByFooter {get; set;}
    public Integer dpcount { get; set; }
   
    public GenerateSOController(ApexPages.StandardController controller) {
        try {
            // Id recordId = controller.getId();
            todayDate = Date.today();
            todayDateTime = System.now().format('dd-MMM-yyyy HH:mm', 'Asia/Dubai');
            String salesOfferId = ApexPages.currentPage().getParameters().get('setSalesOffersId');
            if (String.isBlank(salesOfferId)) {
                //salesOfferId = controller.getId();
            }
            System.debug('salesOfferId  ID: ' + salesOfferId );      
            List<Sales_Offer__c> soList = [SELECT Id , name,Project__r.name,Inventory__c, Inventory__r.Unit_Type__c,CreatedDate,Project__r.Google_Location_Map__c,Inventory__r.Building__c,
                                           Inventory__r.Project__r.Name, Inventory__r.Unit_Name__c, Inventory__r.Gross_Area__c,Inventory__r.Unit_Price_Number__c,Inventory__r.Unit_Plan_Sample__c,
                                           Discount_Per__c, Selling_Price__c,Registration_fee__c,Inventory__r.Unit_Plan_URL__c,Inventory__r.Unit_Plan_Image__c,Remaining_Installmet_Per__c,Remaining_no_of_Payments__c,
                                           Agency__r.Name, Agent__r.First_Name__c, Agent__r.Last_Name__c,Inventory__r.Parking_slot__c,
                                           Remaining_Payment_Amount__c, CreatedBy.Name from Sales_Offer__c WHERE Id  = :salesOfferId  ORDER BY CreatedDate DESC  LIMIT 1];
            System.debug('Sales Offer Query Result: ' + soList.size());
           
           
            if (!soList.isEmpty()) {
                so = soList[0];
                System.debug('Sales Offer ID: ' + so.Id);
            } else {
                ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'No Sales Offer found for this ID.'));
                return;
            }
           
            if(so.CreatedBy.Name.contains('Agency App(External)'))
            {
                CreatedByFooter = so.Agent__r.First_Name__c + ' ' + so.Agent__r.Last_Name__c + ' (' + so.Agency__r.Name + ')';
            }
            else
            {
                CreatedByFooter = so.CreatedBy.Name;
            }

            Map<Id, Date> percentageDateMap = new Map<Id, Date>();
            percentageDateMap = PaymentPlanUtil.getContructionMilestones(so.Inventory__r?.Building__c);

           
            List<Payment_Line_Item__c> payments = [SELECT Id, Payment_Date__c, Selected_Payment_Plan__r.Sales_Offer__c,Percent__c, Due_Amount_Number__c, Installment__c,Payment_Milestone__c, Payment_Milestone_Name__c,Milestone__r.Months__c,Milestone__r.Event_Type__c,Milestone__r.Percentage__c
                                                   FROM Payment_Line_Item__c
                                                   WHERE Installment__c = 'DP'
                                                   AND Selected_Payment_Plan__r.Sales_Offer__c = :salesOfferId];
            if (!payments.isEmpty()) {
                Decimal totalDueAmount = 0;
                Decimal totalPercent = 0;
                dpPayment = payments[0];
                for (Payment_Line_Item__c p : payments) {
                    totalDueAmount += (p.Due_Amount_Number__c != null ? p.Due_Amount_Number__c : 0);
                    totalPercent   += (p.Percent__c != null ? p.Percent__c : 0);
                }
                dpcount = payments.size();
                dpPayment.Due_Amount_Number__c = totalDueAmount;
                dpPayment.Percent__c = totalPercent;
                
            } else {
                dpPayment = new Payment_Line_Item__c();
                dpcount = 0;
            }
            allPayments = [SELECT Id,Milestone__c, Payment_Date__c, Selected_Payment_Plan__r.Sales_Offer__c,Percent__c, Due_Amount_Number__c, Installment__c,Payment_Milestone__c, Payment_Milestone_Name__c,Milestone__r.Months__c,Milestone__r.Event_Type__c,Milestone__r.Percentage__c
                           FROM Payment_Line_Item__c
                           WHERE Selected_Payment_Plan__r.Sales_Offer__c = :salesOfferId
                           ORDER BY Installment__c];

            for (Payment_Line_Item__c pli : allPayments) {
                if (pli.Payment_Milestone_Name__c != 'On Completion') {
                    pli.Payment_Date__c = PaymentPlanUtil.getdatefromMonth(pli?.Milestone__r?.Months__c);
                }

                if (percentageDateMap != null && (pli.Milestone__r.Event_Type__c == 'Percentage' || pli.Payment_Milestone_Name__c == 'On Completion')){
                    pli.Payment_Date__c = percentageDateMap.get(pli.Milestone__c);
                }
           }

        PaymentPlanUtil.sortAndarrange(allPayments);

        } catch(Exception e){
            system.debug('Exception Occurred -->'+e.getMessage());
        }
    }
   
}