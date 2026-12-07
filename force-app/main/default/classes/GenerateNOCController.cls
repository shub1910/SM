public class GenerateNOCController {

    public Date Today { get { return Date.today(); }}
    public Case caseRecord { get; set; }
    public Buyer__c	existingBuyer { get; set; }
    public Buyer__c	newBuyer { get; set; }
    public string existingBuyerName{ get; set; }
    public string existingBuyerArabicName{ get; set; }
    public string newBuyerName{ get; set; }
    public string newBuyerArabicName{ get; set;}

    public GenerateNOCController(ApexPages.StandardController controller) {
            String recordId;
            recordId = controller.getId();
            caseRecord = [SELECT Id,Existing_Customer_Unit__r.Inventory__r.Name,Existing_Customer_Unit__r.Sellable_Area_Sqft__c,Existing_Customer_Unit__r.Building_Name__c,Sales_Booking__c,New_Sales_Booking__c from Case where Id =: recordId];

            if(caseRecord != null && caseRecord.Sales_Booking__c != null) {
                Sales_Booking__c existingBooking =  [Select Id,(SELECT Id,First_Name__c,Last_Name__c,First_Name_Arabic__c,Arabic_Last_Name__c,Nationality__c,Passport_Number__c from Buyers__r where Primary_Party__c = true) from Sales_Booking__c where ID =: caseRecord.Sales_Booking__c];
                List<Buyer__c> buyers = existingBooking.Buyers__r;
                if(buyers != null && !buyers.isEmpty()){
                    existingBuyer = buyers[0];
                    if( existingBuyer != null){
                        if(existingBuyer.First_Name__c != null ){
                            existingBuyerName = existingBuyer.First_Name__c +' ';
                        }
                        if(existingBuyer.Last_Name__c != null){
                            existingBuyerName = existingBuyerName + existingBuyer.Last_Name__c;
                        }
                      
                        if(existingBuyer.First_Name_Arabic__c != null && existingBuyer.First_Name_Arabic__c != ''){
                            existingBuyerArabicName = existingBuyer.First_Name_Arabic__c.reverse() +' ';
                        }
                        if(existingBuyer.Arabic_Last_Name__c != null && existingBuyer.Arabic_Last_Name__c != ''){
                            existingBuyerArabicName = existingBuyerArabicName + existingBuyer.Arabic_Last_Name__c.reverse();
                        }
                    }
                }   
            }
            if(caseRecord != null && caseRecord.New_Sales_Booking__c != null) {
                Sales_Booking__c newBooking =  [Select Id,(SELECT Id,First_Name__c,Last_Name__c,First_Name_Arabic__c,Arabic_Last_Name__c,Nationality__c,Passport_Number__c from Buyers__r where Primary_Party__c = true) from Sales_Booking__c where ID =: caseRecord.New_Sales_Booking__c];
                List<Buyer__c> newBuyers = newBooking.Buyers__r;
                if(newBuyers != null && !newBuyers.isEmpty()){
                    newBuyer = newBuyers[0];
                    if( newBuyer != null){
                        if(newBuyer.First_Name__c != null){
                            newBuyerName = newBuyer.First_Name__c +' ';
                        } 
                        if(newBuyer.Last_Name__c != null){
                            newBuyerName = newBuyerName + newBuyer.Last_Name__c;
                        }
                        if(newBuyer.First_Name_Arabic__c != null && newBuyer.First_Name_Arabic__c != ''){
                            newBuyerArabicName = newBuyer.First_Name_Arabic__c.reverse();
                        }
                        if(newBuyer.Arabic_Last_Name__c != null && newBuyer.Arabic_Last_Name__c != ''){
                            newBuyerArabicName = newBuyerArabicName +' '+newBuyer.Arabic_Last_Name__c.reverse();
                        }
                    }
                }   
            }   
    }
}