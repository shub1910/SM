public class OtherChargesController {
    @AuraEnabled
    public static List<otherChargesWrapper> getOtherChargesData(string salesbookingId){
        List<otherChargesWrapper> otherchargeslisttoSend = new List<otherChargesWrapper>();
        Sales_Booking__c salesBooking = [select id,project__c,(select id,name,Inventory__c,Unit_Price_Number__c,Inventory__r.Unit_Price_Number__c from Customer_Units__r) from Sales_Booking__c where id =:salesbookingId];
        List<Other_Charges__c> otherChargesList =[select Id,Name,Price_Number__c,Net_Price__c,Calculation_Type__c,Charges_Name__c,Project__c,Rate__c from Other_Charges__c where Project__c =: salesBooking.Project__c];
        for(Other_Charges__c othercharges : otherChargesList){
            //for(Customer_Unit__c unit : salesBooking.Customer_Units__r){
                otherChargesWrapper rec = new otherChargesWrapper();
                rec.Name = othercharges.Name;
                //rec.UnitName = unit.name;
                rec.chargesName = othercharges.Charges_Name__c;
                system.debug('in if'+ othercharges.Charges_Name__c);
                /*system.debug('in if'+unit.Inventory__c);
                if( othercharges.Calculation_Type__c == '% of Basic' && unit.Unit_Price_Number__c != null && othercharges.Rate__c != NULL){
                  system.debug('in if');
                  rec.price =(othercharges.Rate__c / 100) * unit.Unit_Price_Number__c ;
                }     
                else{*/
                    rec.price = othercharges.Price_Number__c;
                //}
                rec.calculationType = othercharges.Calculation_Type__c;
                rec.rate = othercharges.Rate__c;
                otherchargeslisttoSend.add(rec);
                system.debug('in rec'+rec);
            //}
        }
        /*if(otherchargeslisttoSend != NULL){
            otherchargeslisttoSend.sort();
        }*/
        
        return otherchargeslisttoSend;
    }
    public class otherChargesWrapper implements Comparable {
        @AuraEnabled public String Name {get;set;}
        @AuraEnabled public String chargesName {get;set;}
        @AuraEnabled public String UnitName {get;set;}
        @AuraEnabled public String calculationType {get;set;}
        @AuraEnabled public Double price {get;set;}
        @AuraEnabled public Double rate {get;set;}
        public Integer compareTo(Object obj) {
            otherChargesWrapper otherRec = (otherChargesWrapper)obj;
            return this.UnitName.compareTo(otherRec.UnitName);
        }
    }
    
}