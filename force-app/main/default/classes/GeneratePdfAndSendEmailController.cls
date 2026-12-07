public class GeneratePdfAndSendEmailController {

    public SalesOfferWrapper salesOfferWrapperObj { get; set; }
    
    @AuraEnabled(cacheable=true)
    public static Boolean directlyCreateSO(){
        String labelValue = System.Label.DirectlyCreateSO;
        List<String> profileNames = labelValue.split(',');
        String currentProfileName = [SELECT Profile.Name FROM User WHERE Id = :UserInfo.getUserId()].Profile.Name;
        return profileNames.contains(currentProfileName);
        // return true;
    }
    
    // method to get picklist values currently just lead mobile country codes
    @AuraEnabled(cacheable=true)
    public static List<String> getPickListValues(){ 
        Schema.DescribeFieldResult fieldResult;  
        List<Schema.PicklistEntry> ple; 
        fieldResult = Lead.Mobile_Country_Code__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        
        List<String> lstMoblieCountryCodes = new List<String>();
        
        for( Schema.PicklistEntry pe : ple) {
            lstMoblieCountryCodes.add(pe.getValue());
        }
        
        return lstMoblieCountryCodes;
    }
    
     @AuraEnabled
    public static Id createSalesOfferRecords(String SalesOfferWrapperJSON) {
        System.debug(SalesOfferWrapperJSON);
        SalesOfferWrapper sow = (SalesOfferWrapper) JSON.deserialize(SalesOfferWrapperJSON, SalesOfferWrapper.class);
               
        Map<Integer, Sales_Offer__c> mapSO = new Map<Integer, Sales_Offer__c>();
        Map<Integer, Selected_Payment_Plan__c> mapSOAndSPP = new Map<Integer, Selected_Payment_Plan__c>();
        Map<Integer, List<Payment_Line_Item__c>> mapSPPAndPL = new Map<Integer, List<Payment_Line_Item__c>>();
        Integer key = 0;
        Id projectId = null;
        
        Set<Id> invIds = new Set<Id>();
        String buildingCode = '';
        String unitType = '';
        
        Set<Id> setPaymentPlanIds = new Set<Id>();
        for(SalesOfferWrapper.Inventory inv : sow.Inventory){
            setPaymentPlanIds.add(inv.selectedPaymentPlanId);
            invIds.add(inv.itemId);
            System.debug('check inv id >>>>> '+inv.itemId);
        }
        
        for(Inventory__c inv : [Select Building__r.Building_Code__c, Unit_Type__c from Inventory__c where Id in : invIds]){
            System.debug('check Building code '+buildingCode);
            if(buildingCode == ''){
                buildingCode =inv.Building__r.Building_Code__c;
            }
            if(unitType == ''){
                unitType = inv.Unit_Type__c;
            }
        }
        
        Map<Id, Payment_Plan__c> mapPaymentPlan = new Map<Id, Payment_Plan__c>([SELECT Id, 
                                                                                (Select Id, Percent__c, Installment__c,
                                                                                 Payment_Milestone__c, Discount__c,
                                                                                 Payment_Milestone__r.Milestone_Event__c,
                                                                                 Date__c
                                                                                 from Payment_Schedules__r) 
                                                                                FROM Payment_Plan__c where Id in :setPaymentPlanIds]);
        
        // Set<Id> setInvIds = new Set<Id>();
        
        for(SalesOfferWrapper.Inventory inv : sow.Inventory){
            
           // setInvIds.add(inv.itemId);
            
            if(projectId == null){
                projectId =  inv.projectId;
                
            }
        }
        
       // Map<Id, Inventory__c> invMap = new Map<Id, Inventory__c>([Select Id, Project__r.Project_Code__c, Usage_Type__c from Inventory__c where Id in : setInvIds]);
               
        
        Map<String, Transaction_Type__c> mapTrType = InvoiceTriggerHandler.getTransactionRecordsForInstallments();
        
        for(SalesOfferWrapper.Inventory inv : sow.Inventory){
            Sales_Offer__c so = new Sales_Offer__c();
            
            so.Customer_Email__c = sow.customerEmail;
            so.Customer_Name__c = sow.firstName + ' ' + sow.lastName;
            so.Inventory__c = inv.itemId;
            so.Project__c = inv.projectId;
            so.Registration_fee__c = 0.04*350528;
            so.Admin_Fees__c = 1000;
            so.Total_Fees__c = 1000 + (0.04*350528);
			            
            if(projectId == null){
                projectId =  inv.projectId;
                
            }
            
            
            Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c();
            spp.Payment_Plan__c = inv.selectedPaymentPlanId;
            List<Payment_Line_Item__c> lstPLs = new List<Payment_Line_Item__c>();
            
            //String combinedKey= projectId +'_'+invMap.get(inv.itemId).Usage_Type__c;
           // System.debug('check combined key >>> '+combinedKey);
            if(inv.paymentLines != null){
                for(SalesOfferWrapper.PaymentScheduleItem pl : inv.paymentLines){
                    Payment_Line_Item__c pli = new Payment_Line_Item__c();
                    pli.Milestone__c = pl.milestoneName;
                    pli.Installment__c = pl.installmentName;
                    
                   /* pli.VAT__c = mapTrType.get(combinedKey).VAT_Rate__c;
                    System.debug('check vat rate >>>> '+ combinedKey +' >>> ' + mapTrType.get(combinedKey).VAT_Rate__c); */
                    
                    System.debug('Check percent '+pl.percent);
                    if(pl.percent != null){
                        pli.Percent__c = Decimal.valueOf(pl.percent);
                        pli.Due_Amount_Number__c = (inv.price * pli.Percent__c)/100;
                    }
                    lstPLs.add(pli); 
                }
                mapSPPAndPL.put(key, lstPLs);
            }else if(mapPaymentPlan.get(inv.selectedPaymentPlanId) != null && mapPaymentPlan.get(inv.selectedPaymentPlanId).Payment_Schedules__r.size() > 0){
                for(Payment_Schedule__c ps : (List<Payment_Schedule__c>) mapPaymentPlan.get(inv.selectedPaymentPlanId).Payment_Schedules__r){
                    Payment_Line_Item__c pli = new Payment_Line_Item__c();
                    pli.Installment__c = ps.Installment__c;
                    pli.Milestone__c = ps.Payment_Milestone__c;
                   /* 
                    //String combinedKey= projectId +'_'+invMap.get(inv.itemId).Usage_Type__c;
                    pli.VAT__c = mapTrType.get(combinedKey).VAT_Rate__c;*/
                    
                    if(ps.Percent__c != null){
                        pli.Percent__c = ps.Percent__c;
                        pli.Due_Amount_Number__c = (inv.price * pli.Percent__c)/100;
                    }
                    if(ps.Payment_Milestone__r.Milestone_Event__c == 'Due On'){
                        pli.Payment_Date__c = ps.Date__c.addMonths(1);
                    }
                    
                   // System.debug('check vat rate >>>> '+ combinedKey +' >>> ' + mapTrType.get(combinedKey).VAT_Rate__c);
                    lstPLs.add(pli);
                }
                mapSPPAndPL.put(key, lstPLs);
            }
			mapSOAndSPP.put(key, spp);            
            mapSO.put(key, so);
            key++;
        }
        Database.insert(mapSO.values());
        
        // Lead record creation
        Lead ldRec = new Lead();
        ldRec.FirstName = sow.firstName;
        ldRec.LastName = sow.lastName;
        ldRec.Mobile_Country_Code__c = sow.mobileCountryCode;
        ldRec.MobilePhone = sow.mobile;
        ldRec.Email = sow.customerEmail;
        ldRec.OwnerId = UserInfo.getUserId();
        ldRec.Interested_Project__c = projectId;
        ldRec.leadSource = 'Self';
        System.debug('check leads '+ ldRec);
        // DML to create Lead Rec
        Database.insert(ldRec);
        
        Set<Id> setSoIds = new Set<Id>();
        for(Integer i : mapSO.keySet()){
            mapSOAndSPP.get(i).Sales_Offer__c = mapSO.get(i).Id;
            setSoIds.add(mapSO.get(i).Id);
        }
        
        //initializeDocGenrationForSalesOffers(setSoIds, projectId, buildingCode, unitType);
        generateAndAttachSO_PDF(setSoIds, projectId, buildingCode, unitType);
        
        Database.insert(mapSOAndSPP.values());
        
        List<Payment_Line_Item__c> lstPLI = new List<Payment_Line_Item__c>();
        for(Integer i : mapSPPAndPL.keySet()){
            for(Payment_Line_Item__c pl : mapSPPAndPL.get(i)){
                pl.Selected_Payment_Plan__c = mapSOAndSPP.get(i).Id;
                lstPLI.add(pl);
            }
        }
        System.debug('Check pli list >> '+ lstPLI);
        Database.insert(lstPLI);
        
        return mapSO.values()[0].Id;
    }
    
    @AuraEnabled
    public static List<Id> createSalesOfferRecordsWithoutLead(String SalesOfferWrapperJSON) {
        System.debug(SalesOfferWrapperJSON);
        SalesOfferWrapper sow = (SalesOfferWrapper) JSON.deserialize(SalesOfferWrapperJSON, SalesOfferWrapper.class);
               
        Map<Integer, Sales_Offer__c> mapSO = new Map<Integer, Sales_Offer__c>();
        Map<Integer, Selected_Payment_Plan__c> mapSOAndSPP = new Map<Integer, Selected_Payment_Plan__c>();
        Map<Integer, List<Payment_Line_Item__c>> mapSPPAndPL = new Map<Integer, List<Payment_Line_Item__c>>();
        Integer key = 0;
        Id projectId = null;
        
        Set<Id> invIds = new Set<Id>();
        String buildingCode = '';
        String unitType = '';
        
        Set<Id> setPaymentPlanIds = new Set<Id>();
        for(SalesOfferWrapper.Inventory inv : sow.Inventory){
            setPaymentPlanIds.add(inv.selectedPaymentPlanId);
            invIds.add(inv.itemId);
            System.debug('check inv id >>>>> '+inv.itemId);
        }
        
        for(Inventory__c inv : [Select Building__r.Building_Code__c, Unit_Type__c from Inventory__c where Id in : invIds]){
            System.debug('check Building code '+buildingCode);
            if(buildingCode == ''){
                buildingCode = inv.Building__r.Building_Code__c;
            }
            if(unitType == ''){
                unitType = inv.Unit_Type__c;
            }
        }
        
        Map<Id, Payment_Plan__c> mapPaymentPlan = new Map<Id, Payment_Plan__c>([SELECT Id, 
                                                                                (Select Id, Percent__c, Installment__c,
                                                                                 Payment_Milestone__c, Discount__c,
                                                                                 Payment_Milestone__r.Milestone_Event__c,
                                                                                 Date__c
                                                                                 from Payment_Schedules__r) 
                                                                                FROM Payment_Plan__c where Id in :setPaymentPlanIds]);
        
        // Set<Id> setInvIds = new Set<Id>();
        Set<Id> setMileStoneIds = new Set<Id>();
        for(SalesOfferWrapper.Inventory inv : sow.Inventory){
            
           // setInvIds.add(inv.itemId);
            
            if(projectId == null){
                projectId = inv.projectId;
                
            }
            
            if(inv.paymentLines != null){
                for(SalesOfferWrapper.PaymentScheduleItem pl : inv.paymentLines){
                    setMileStoneIds.add(pl.milestoneName);
                }
            }
        }
        map<Id, Payment_Milestones__c> mapMileStone = new Map<Id, Payment_Milestones__c>([Select Id, Milestone_Event__c from Payment_Milestones__c where Id in :setMileStoneIds]);
       // Map<Id, Inventory__c> invMap = new Map<Id, Inventory__c>([Select Id, Project__r.Project_Code__c, Usage_Type__c from Inventory__c where Id in : setInvIds]);
               
        
        Map<String, Transaction_Type__c> mapTrType = InvoiceTriggerHandler.getTransactionRecordsForInstallments();
        
        for(SalesOfferWrapper.Inventory inv : sow.Inventory){
            Sales_Offer__c so = new Sales_Offer__c();
            Decimal amountwithoutDP = 0.0;
            Decimal perwithoutDP = 0.0;
            Integer countwithoutDP = 0;
            so.Customer_Email__c = sow.customerEmail;
            so.Customer_Name__c = sow.firstName + ' ' + sow.lastName;
            so.Inventory__c = inv.itemId;
            so.Project__c = inv.projectId;
            so.Registration_fee__c = inv.sellingPrice != null ? (inv.sellingPrice * 0.04).setScale(2) : 0;
            so.Admin_Fees__c = inv.otherCharges != null ? inv.otherCharges.setScale(2) : 0;
            so.Total_Fees__c = (so.Registration_fee__c + so.Admin_Fees__c).setScale(2);
            so.Eligible_Discount__c = inv.discountId;
            so.Selling_Price__c = inv.sellingPrice != null ? inv.sellingPrice.setScale(2) : 0;
            // so.Registration_fee__c = 0.04*350528;
            // so.Admin_Fees__c = 1000;
            // so.Total_Fees__c = 1000 + (0.04*350528);
            
            if(projectId == null){
                projectId =  inv.projectId;
            }
            
            
            Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c();
            spp.Payment_Plan__c = inv.selectedPaymentPlanId;
            List<Payment_Line_Item__c> lstPLs = new List<Payment_Line_Item__c>();
            
            //String combinedKey= projectId +'_'+invMap.get(inv.itemId).Usage_Type__c;
           // System.debug('check combined key >>> '+combinedKey);
            if(inv.paymentLines != null){
                for(SalesOfferWrapper.PaymentScheduleItem pl : inv.paymentLines){
                    Payment_Line_Item__c pli = new Payment_Line_Item__c();
                    pli.Milestone__c = pl.milestoneName;
                    pli.Installment__c = pl.installmentName;
                    
                   
                   /* pli.VAT__c = mapTrType.get(combinedKey).VAT_Rate__c;
                    System.debug('check vat rate >>>> '+ combinedKey +' >>> ' + mapTrType.get(combinedKey).VAT_Rate__c); */
                    
                    System.debug('Check percent '+pl.percent);
                    if(pl.percent != null){
                        pli.Percent__c = Decimal.valueOf(pl.percent).setScale(2);
                        if(inv.sellingPrice != null ) pli.Due_Amount_Number__c = ((inv.sellingPrice * pli.Percent__c)/100).setScale(2);
    
                        if(!pli.Installment__c.containsIgnoreCase('DP')){
                            amountwithoutDP += pli.Due_Amount_Number__c;
                            perwithoutDP += pli.Percent__c;
                            countwithoutDP += 1;
                        }
                    }
                    
                    
                    if(mapMileStone.containsKey(pl.milestoneName)){
                        String temp = mapMileStone.get(pl.milestoneName).Milestone_Event__c;
                        
                        if(temp.equalsIgnoreCase('Due On')){
                                pli.Payment_Date__c = System.today().addMonths(1);
                            
                        }else if(temp.equalsIgnoreCase('Immediate')){
                                pli.Payment_Date__c = System.today();
                        }
                    }
                    
                    lstPLs.add(pli); 
                }
                so.Remaining_Installmet_Per__c = perwithoutDP.setScale(2);
                so.Remaining_Payment_Amount__c = String.valueOf(amountwithoutDP.setScale(2));
                so.Remaining_no_of_Payments__c = String.valueOf(countwithoutDP);
    
                mapSPPAndPL.put(key, lstPLs);
            }else if(mapPaymentPlan.get(inv.selectedPaymentPlanId) != null && mapPaymentPlan.get(inv.selectedPaymentPlanId).Payment_Schedules__r.size() > 0){
                for(Payment_Schedule__c ps : (List<Payment_Schedule__c>) mapPaymentPlan.get(inv.selectedPaymentPlanId).Payment_Schedules__r){
                    Payment_Line_Item__c pli = new Payment_Line_Item__c();
                    pli.Installment__c = ps.Installment__c;
                    pli.Milestone__c = ps.Payment_Milestone__c;
    
                   
                   /* 
                    //String combinedKey= projectId +'_'+invMap.get(inv.itemId).Usage_Type__c;
                    pli.VAT__c = mapTrType.get(combinedKey).VAT_Rate__c;*/
                    
                    if(ps.Percent__c != null){
                        pli.Percent__c = ps.Percent__c.setScale(2);
                        if(inv.sellingPrice != null ) pli.Due_Amount_Number__c = ((inv.sellingPrice * pli.Percent__c)/100).setScale(2);
    
                        if(!pli.Installment__c.containsIgnoreCase('DP')){
                            amountwithoutDP += pli.Due_Amount_Number__c;
                            perwithoutDP += pli.Percent__c;
                            countwithoutDP += 1;
                        }
                    }
                    if(ps.Payment_Milestone__r.Milestone_Event__c == 'Due On'){
                        pli.Payment_Date__c = System.today().addMonths(1);//ps.Date__c.addMonths(1);
                    }else if(ps.Payment_Milestone__r.Milestone_Event__c.equalsIgnoreCase('Immediate')){
                        pli.Payment_Date__c = System.today();
                    }
                    
                   // System.debug('check vat rate >>>> '+ combinedKey +' >>> ' + mapTrType.get(combinedKey).VAT_Rate__c);
                    lstPLs.add(pli);
                }
                so.Remaining_Installmet_Per__c = perwithoutDP.setScale(2);
                so.Remaining_Payment_Amount__c = String.valueOf(amountwithoutDP.setScale(2));
                so.Remaining_no_of_Payments__c = String.valueOf(countwithoutDP);
                mapSPPAndPL.put(key, lstPLs);
            }
            mapSOAndSPP.put(key, spp);            
            mapSO.put(key, so);
            key++;
        }
        Database.insert(mapSO.values());
        
        // Lead record creation
    /*    Lead ldRec = new Lead();
        ldRec.FirstName = sow.firstName;
        ldRec.LastName = sow.lastName;
        ldRec.Mobile_Country_Code__c = sow.mobileCountryCode;
        ldRec.MobilePhone = sow.mobile;
        ldRec.Email = sow.customerEmail;
        ldRec.OwnerId = UserInfo.getUserId();
        ldRec.Interested_Project__c = projectId;
        ldRec.leadSource = 'Self';
        System.debug('check leads '+ ldRec);
        // DML to create Lead Rec
        Database.insert(ldRec);*/
        
        Set<Id> setSoIds = new Set<Id>();
        for(Integer i : mapSO.keySet()){
            mapSOAndSPP.get(i).Sales_Offer__c = mapSO.get(i).Id;
            setSoIds.add(mapSO.get(i).Id);
        }
        
        System.debug('Initializing for doc generation');
        //initializeDocGenrationForSalesOffers(setSoIds, projectId, buildingCode, unitType);
        generateAndAttachSO_PDF(setSoIds,projectId, buildingCode, unitType);
        
        Database.insert(mapSOAndSPP.values());
        
        List<Payment_Line_Item__c> lstPLI = new List<Payment_Line_Item__c>();
        for(Integer i : mapSPPAndPL.keySet()){
            for(Payment_Line_Item__c pl : mapSPPAndPL.get(i)){
                pl.Selected_Payment_Plan__c = mapSOAndSPP.get(i).Id;
                lstPLI.add(pl);
            }
        }
        System.debug('Check pli list >> '+ lstPLI);
        Database.insert(lstPLI);
        
        return new List<Id>(setSoIds);
    }
    
       
   //Added  for generating doc after  creating sales offers
    /*public static void initializeDocGenrationForSalesOffers(set<Id> setSalesOffersId, Id projectId, String buildingCode, String unitType){
        System.debug('Check Project Id '+projectId);
        Project__c proj;
        
        for(Project__c p :[SELECT Id, Project_Code__c FROM Project__c where Id =:projectId]){
            proj =p;
        }
        System.debug('Drawing fro '+proj.Id);
        if(proj != null){
            System.debug('Check Building code and proj '+buildingCode +'>>> '+proj.Project_Code__c);
            CreateDrawloopDoc.createDocument(setSalesOffersId, proj.Project_Code__c, 'SO', buildingCode, unitType);  
        }
    }*/
    @future(callout=true)
    public static void generateAndAttachSO_PDF(Set<Id> setSalesOffersId,Id projectId, String buildingCode, String unitType) {
    for (Id soId : setSalesOffersId) {
        try {
            PageReference pdfPage = Page.GenerateSalesOffer; 
            pdfPage.getParameters().put('setSalesOffersId', soId);

            Blob pdfBlob = pdfPage.getContentAsPDF();

            ContentVersion cv = new ContentVersion();
            cv.Title = 'SalesOffer_' + soId;
            cv.PathOnClient = 'SalesOffer_' + soId + '.pdf';
            cv.VersionData = pdfBlob;
            cv.Origin = 'H';
            insert cv;

            Id contentDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;

            ContentDocumentLink cdl = new ContentDocumentLink();
            cdl.LinkedEntityId = soId;
            cdl.ContentDocumentId = contentDocId;
            cdl.ShareType = 'V';
            cdl.Visibility = 'AllUsers';
            insert cdl;

            System.debug('PDF successfully attached to Sales Offer: ' + soId);
        } catch (Exception e) {
            System.debug('Error generating/attaching PDF for Sales Offer: ' + soId + ' => ' + e.getMessage());
        }
    }
}
    

   @AuraEnabled
    public static List<soPreviewWrapper> getSORecordsForSelectedInventories(List<Id> salesOffersIds){
        try {
            List<soPreviewWrapper> soWrapperList = new List<soPreviewWrapper>();
            Map<Id, Id> soIdToCdId = new Map<Id, Id>();
            for(ContentDocumentLink itr: [SELECT Id, SystemModstamp, ContentDocument.Title, ContentDocument.LatestPublishedVersionId, ContentDocumentId,LinkedEntityId FROM ContentDocumentLink WHERE ContentDocument.Title LIKE '%SalesOffer%' AND LinkedEntityId IN :salesOffersIds ORDER BY SystemModstamp DESC]
            ){
                if(!soIdToCdId.containsKey(itr.LinkedEntityId)){
                    soIdToCdId.put(itr.LinkedEntityId, itr.ContentDocumentId);
                }
            }
            System.debug('soIdToCdId: '+JSON.serialize(soIdToCdId));
 
            for(Sales_Offer__c salesOffer : [SELECT Id,Name,Inventory__r.Unit_Code__c, (SELECT Id,Document_Type__c,Document_Available__c,View_Document__c from documents__r where Document_Type__c LIKE  'SO' AND Document_Available__c = 'Yes' AND createdDate = TODAY LIMIT 1) from Sales_Offer__c where Id IN : salesOffersIds AND createdDate = TODAY AND createdById =: UserInfo.getUserId()]){
                soPreviewWrapper soWrapper = new soPreviewWrapper();
                soWrapper.salesOffer = salesOffer;
               // String basepath = '/sfc/servlet.shepherd/document/download/';
                soWrapper.document = (soIdToCdId.containsKey(salesOffer.Id)) ? new Document__c(File_URL__c = '/'  + soIdToCdId.get(salesOffer.Id)) : null;
                System.debug('SO File URL: ' + soWrapper.document.File_URL__c);
                soWrapper.isDocUploaded = soIdToCdId.containsKey(salesOffer.Id);
                soWrapper.docStatus = (soWrapper.isDocUploaded) ? 'Success' : 'In Progress';
                soWrapper.isDisabled = !soWrapper.isDocUploaded;
                soWrapperList.add(soWrapper);
            }
            return (soWrapperList.size() > 0) ? soWrapperList : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    public class soPreviewWrapper{

        @AuraEnabled
        public Sales_Offer__c salesOffer;
        @AuraEnabled
        public Document__c document;
        @AuraEnabled
        public Boolean isDocUploaded;
        @AuraEnabled
        public String docStatus;
        @AuraEnabled
        public Boolean isDisabled;
        
    }
    
}