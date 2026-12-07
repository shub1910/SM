public class RejectAdditionToJointBuyer {
    
	@InvocableMethod(label='Rejected to Add in Addition of joint Buyer' description='Rejected to Add in Addition of joint Buyer')
    public static void rejectedToAdd(List<Id> caseId){
        
        List<Joint_Buyer__c> jointBuyerList = [SELECT id,Buyer__r.Status__C,Action_Type__c,Buyer__c,Buyer__r.Sales_Booking__c,Case__r.Sales_Booking__c, Case__r.Status,Case__c,Case__r.RecordType.DeveloperName,Old_Ownership_Percentage__c FROM Joint_Buyer__c 
                                               WHERE Case__c IN :caseId AND (Action_Type__c =  'Added' OR Action_Type__c =  'Deletion' OR Action_Type__c ='Retained')];
											   
		if(jointBuyerList != null && jointBuyerList.size() > 0 && jointBuyerList[0].Case__r.RecordType.DeveloperName == 'Addition_of_Joint_Buyer'){
			List<Buyer__c> buyerList = new List<Buyer__c>();
			List<Case> caseList = new List<Case>();
			for(Joint_Buyer__c jointBuyerObj :jointBuyerList){
			
				if(jointBuyerObj.Action_Type__c == 'Retained'){
					Buyer__c buyerObj = new Buyer__c();
					buyerObj.Ownership_Percentage__c = jointBuyerObj.Old_Ownership_Percentage__c;
					buyerObj.Sales_Booking__c = jointBuyerObj.Case__r.Sales_Booking__c;
                buyerObj.id = jointBuyerObj.Buyer__c;
				
				buyerList.add(buyerObj);
				}
				if(jointBuyerObj.Action_Type__c == 'Added'){
					Buyer__c buyerObj = new Buyer__c();
					//buyerObj.Sales_Booking__c = null;
					buyerObj.Sales_Booking__c = jointBuyerObj.Case__r.Sales_Booking__c;
				buyerObj.Status__C = 'Inactive';
				buyerObj.Ownership_Percentage__c = jointBuyerObj.Old_Ownership_Percentage__c;
                buyerObj.id = jointBuyerObj.Buyer__c;
				buyerList.add(buyerObj);
				}
				
				
				
			}
			update buyerList;
			Case caseObj = new Case();
			caseObj.id = jointBuyerList[0].Case__c;
			caseObj.Status = 'Cancelled';
			update caseObj;
			
		
		}else if(jointBuyerList != null && jointBuyerList.size() > 0 && jointBuyerList[0].Case__r.RecordType.DeveloperName == 'Deletion_of_Joint_Buyer'){
		
			List<Buyer__c> buyerList = new List<Buyer__c>();
			for(Joint_Buyer__c jointBuyerObj :jointBuyerList){
				
				if(jointBuyerObj.Action_Type__c == 'Retained'){
					Buyer__c buyerObj = new Buyer__c();
					buyerObj.Ownership_Percentage__c = jointBuyerObj.Old_Ownership_Percentage__c;
					buyerObj.Sales_Booking__c = jointBuyerObj.Case__r.Sales_Booking__c;
                buyerObj.id = jointBuyerObj.Buyer__c;
				buyerList.add(buyerObj);
				}
				if(jointBuyerObj.Action_Type__c == 'Deletion'){
					Buyer__c buyerObj = new Buyer__c();
				buyerObj.Sales_Booking__c = jointBuyerObj.Case__r.Sales_Booking__c;
				buyerObj.Status__C = 'Active';
				buyerObj.Ownership_Percentage__c = jointBuyerObj.Old_Ownership_Percentage__c;
                buyerObj.id = jointBuyerObj.Buyer__c;
				buyerList.add(buyerObj);
			}
				
				
			}
			update buyerList;
			Case caseObj = new Case();
			caseObj.id = jointBuyerList[0].Case__c;
			caseObj.Status = 'Cancelled';
			update caseObj;
		
		
		}
											   
											   
        
		
		 
        
    }

}