/********************************************************************************
 * Class Name   : FurniturePackageHelper.cls
 * Created date : 12-11-2025
 * Created by   : Adarsh Puthalath
 * Description  : 
 * 
 * Version  | Modified Date | Modified By      |  Description
 * ------------------------------------------------------------------------------
 * 1.0      | 12-11-2025    | Adarsh Puthalath | Initial version
 *************************************************************************************/
public class FurniturePackageHelper {

    public static void createFurniturePaymentPlan(List<Customer_Unit__c> customerUnits, Map<Id,List<cls_FurniturePP>> furniturePPInvMap, Boolean isMyAvailability){
        List<Selected_Payment_Plan__c> selectedPPList = new List<Selected_Payment_Plan__c>();
        Map<Id,List<cls_FurniturePP>> furniturePPCuMap = new Map<Id,List<cls_FurniturePP>>();
        Set<String> milestoneSetIds = new Set<String>();
        Set<Id> furniturePackageIds = new Set<Id>();
        Map<String,Payment_Milestones__c> mileStoneMapDefaultMap = new Map<String,Payment_Milestones__c>();

        for(Payment_Milestones__c payMS : [SELECT Id,Type__c FROM Payment_Milestones__c where Months__c = 0]) {
            milestoneSetIds.add(payMS.Id);
            mileStoneMapDefaultMap.put(payMS.Type__c, payMS);
        }

        for(Customer_Unit__c cu : customerUnits) {
            if(cu.Furniture_Package__c != null) {
                Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
                    Sales_Booking__c = cu.Sales_Booking__c,
                    Customer_Unit__c = cu.Id,
                    Furniture_Package__c = cu.Furniture_Package__c,
                    Is_Furniture_Package__c = true,
                    Is_Active__c = true,
                    Version__c = 1
                );
                selectedPPList.add(spp);

                if(furniturePPInvMap != null && furniturePPInvMap.containsKey(cu.Inventory__c)){
                    furniturePPCuMap.put(cu.Id,furniturePPInvMap.get(cu.Inventory__c));
                }

                furniturePackageIds.add(cu.Furniture_Package__c);
            }
        }

        if(!selectedPPList.isEmpty()) {
            insert selectedPPList;

            Map<Id, Furniture_Package__c> furniturePackageMap = new Map<Id, Furniture_Package__c>([SELECT Id, Name, Price__c, VAT__c,Discount__c, Price_After_Discount__c   
                                                                FROM Furniture_Package__c WHERE Id IN :furniturePackageIds]);

            List<Payment_Line_Item__c> paymentLineItems = new List<Payment_Line_Item__c>();
            List<Selected_Payment_Plan__c> sppUpdateList = new List<Selected_Payment_Plan__c>();

            for(Selected_Payment_Plan__c spp : selectedPPList) {
                Decimal fpTotalAmount = 0;
                Decimal fpDiscountPer = 0;
                Decimal fpVATPercent = 0;

                if(isMyAvailability && spp.Furniture_Package__c != null) {
                    Furniture_Package__c fpRecord = furniturePackageMap.get(spp.Furniture_Package__c);
                    Payment_Line_Item__c lineItem = new Payment_Line_Item__c(
                        Selected_Payment_Plan__c = spp.Id,
                        Installment__c = 'FP001',
                        Milestone__c = mileStoneMapDefaultMap.containsKey('Date Based') ? mileStoneMapDefaultMap.get('Date Based').Id : null,
                        Percent__c = 100,
                        Due_Type__c = 'Date Based',
                        Due_Amount__c = fpRecord.Price_After_Discount__c,
                        Due_Amount_Number__c = fpRecord.Price_After_Discount__c,
                        VAT_Rate__c = fpRecord.VAT__c,
                        Payment_Date__c = System.today()
                    );
                    paymentLineItems.add(lineItem);
                    fpTotalAmount = fpRecord.Price__c;
                    fpDiscountPer = fpRecord.Discount__c;
                    fpVATPercent = fpRecord.VAT__c;
                }else{
                    List<cls_FurniturePP> furniturePPList = furniturePPCuMap.get(spp.Customer_Unit__c);
                    if(furniturePPList != null && !furniturePPList.isEmpty()){
                        for(cls_FurniturePP itr: furniturePPList){
                            Payment_Line_Item__c lineItem = new Payment_Line_Item__c(
                                Selected_Payment_Plan__c = spp.Id,
                                Installment__c = itr.instal,
                                Milestone__c = itr.paymil,
                                Percent__c = itr.percentage,
                                Due_Type__c = itr.dueType,
                                Due_Amount__c = itr.amount,
                                Due_Amount_Number__c = itr.amount,
                                VAT_Rate__c = itr.furVAT
                            );

                            lineItem.Payment_Date__c = milestoneSetIds.contains(itr.paymil)? System.today() : itr.dueDate;
                            fpTotalAmount = itr.totFPPrice != null ? itr.totFPPrice : 0;
                            fpDiscountPer = itr.discPer != null ? itr.discPer : 0;
                            fpVATPercent = itr.furVAT != null ? itr.furVAT : 0;
                            paymentLineItems.add(lineItem);
                        }
                    }
                }

                spp.Discount__c = fpDiscountPer;
                spp.Furniture_Package_Total_Amount__c = fpTotalAmount;
                spp.VAT_Percent__c = fpVATPercent;
                sppUpdateList.add(spp);
            }

            if(!paymentLineItems.isEmpty()) {
                insert paymentLineItems;
            }

            if(!sppUpdateList.isEmpty()){
                update sppUpdateList;
            }
        }
    }

    public class cls_FurniturePP{
        public String instal;
        public String dueType;
        public Date dueDate;
        public Decimal percentage;
        public Id payMil;
        public Decimal amount;
        public String milId;
        public Decimal totFPPrice;
        public Id unitRecId;
        public Decimal totFPDiscPrice;
        public Decimal discPer;
        public Decimal furVAT;
    }
}