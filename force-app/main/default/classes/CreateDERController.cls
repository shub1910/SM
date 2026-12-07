public without sharing class CreateDERController {
    
    private static Id dertask = Schema.SObjectType.Task.getRecordTypeInfosByName().get('DER').getRecordTypeId(); 
    public class InitValues {
        @AuraEnabled public List<Map<String, String>> furniturePackageOptions;
        @AuraEnabled public Map<Id, Furniture_Package__c> furnitureMap;
        @AuraEnabled public List<Map<String, String>> discountoptions;
        @AuraEnabled public Payment_Plan__c defaultPaymentPlan;
        @AuraEnabled public List<Payment_Plan__c> paymentPlans;
        @AuraEnabled public List<Map<String, String>> modeOfPaymentOptions;
        @AuraEnabled public Decimal defaultTokenAmount;
        @AuraEnabled public Boolean hasDefault;

        @AuraEnabled public Map<String,List<Map<String, String>>> fPOptionsByTopology; 
        @AuraEnabled public Map<String,Boolean> fPOptionsByDefaultTopology;
    }

    @AuraEnabled
    public static InitValues getInitValues(Id buildingId, Id projectId) {
        InitValues initValues = new InitValues();    
        // Get Furniture Packages
        Map<Id, Furniture_Package__c> furnitureMap = new Map<Id, Furniture_Package__c> ([SELECT Id, Name,Unit_Type__c,Description__c, Price__c, VAT_Amount__c, Project__c, Project__r.Name, Default__c,VAT__c,Discount__c,Price_After_discount__c FROM Furniture_Package__c WHERE Project__c = :projectId AND Active__c = true AND Hide_On_DER__c = 'No' ORDER BY Default__c ASC]); //adarsh
        
        Map<String,List<Map<String, String>>> fPOptByTopology = new Map<String,List<Map<String, String>>>(); 
        Map<String,Boolean> fPOptByDefaultTopology = new Map<String,Boolean>(); 

        List<Map<String, String>> furniturePackageOptions = new List<Map<String, String>>();
        for (Furniture_Package__c pkg :furnitureMap.values()) {
            if (!fPOptByTopology.containsKey(pkg.Unit_Type__c)) {
                fPOptByTopology.put(pkg.Unit_Type__c, new List<Map<String, String>>());
            }

            fPOptByTopology.get(pkg.Unit_Type__c).add(new Map<String, String>{'label' => pkg.Name,'value' => pkg.Id});

            if(pkg.Default__c == 'Yes') {
                initValues.hasDefault = true;
                fPOptByDefaultTopology.put(pkg.Unit_Type__c, true);
            }

            furniturePackageOptions.add(new Map<String, String> { 'label' => pkg.Name, 'value' => pkg.Id });
        }

        if (furniturePackageOptions.isEmpty()){
            furniturePackageOptions.add(new Map<String, String>{ 'label' => 'No Furniture Packages', 'value' => '' });
        }
        
        // Get Default Payment Plan
        List<Payment_Plan__c> defaultPaymentPlans = [SELECT Id, Name, Building__c,DP_Percentage__c,DP_Split__c, Default_Plan__c, Active__c, End_Date__c, Project__c,is_FGR__c,Approval_Step_Status__c FROM Payment_Plan__c WHERE Building__c =:buildingId 
                                                     AND Active__c = true  AND End_Date__c >=TODAY AND Start_Date__c <= TODAY  ORDER BY createddate DESC];
        List<Payment_Plan__c> tempList = new List<Payment_Plan__c> ();
        for (Payment_Plan__c plan :defaultPaymentPlans) {
            if(String.isNotBlank(plan.Approval_Step_Status__c) && plan.Approval_Step_Status__c.containsIgnoreCase('approved')){
                if (plan.Default_Plan__c && initValues.defaultPaymentPlan == null) {
                    initValues.defaultPaymentPlan = plan;
                } 
                tempList.add(plan);
            }
        }
        if(!tempList.isEmpty()) {
            initValues.paymentPlans = tempList;    
        }
        // Get Mode of Payment Options
        Schema.DescribeFieldResult fieldResult = Deal_Exception_Request__c.Mode_of_payment__c.getDescribe();
        List<Map<String, String>> modeOfPaymentOptions = new List<Map<String, String>>();
        for (Schema.PicklistEntry entry : fieldResult.getPicklistValues()) {
            if (entry.isActive()) {
                modeOfPaymentOptions.add(new Map<String, String> { 'label' => entry.getLabel(), 'value' => entry.getValue() });
            }
        }
        initValues.furnitureMap = furnitureMap;
        initValues.furniturePackageOptions = furniturePackageOptions;
        initValues.modeOfPaymentOptions = modeOfPaymentOptions;

        //adarsh
        initValues.fPOptionsByTopology = fPOptByTopology;
        initValues.fPOptionsByDefaultTopology = fPOptByDefaultTopology;
        return initValues;
    }


    @AuraEnabled
    public static Map<String, Object> getAgencyDetails(Id agencyId){
        Map<String, Object> result = new  Map<String, Object>();
        try {
            Agency__c agency = [SELECT Id, Name, RecordType.Name FROM Agency__c WHERE Id = :agencyId LIMIT 1];
            result.put('RecordType', agency?.RecordType?.Name); 
            result.put('Id', agency?.Id); 
            result.put('Name', agency?.Name);
            return result;
        } catch (Exception e) {            
            throw new AuraHandledException(e.getMessage());
        }
    }


    @AuraEnabled
    public static List<Map<String, String>> getDiscountOptions(Id buildingId, Id paymentPlanId) {
        List<Map<String, String>> discountOptions = new List<Map<String, String>>();
        List<Eligible_Discount__c> eligibleDiscounts = [SELECT Id, Name, Discount__c, Discount__r.Name, Total_Discount_Percent__c, Standard_Discount_Percent__c, Additioanl_Discount_Percent__c, Bulk_Discount_Percent__c, recordType.Name
            FROM Eligible_Discount__c WHERE Approval_Status__c = 'Approved' AND Building__c = :buildingId AND (Payment_Plan__c = null OR Payment_Plan__c = :paymentPlanId)];
        for (Eligible_Discount__c ed : eligibleDiscounts) {
            discountOptions.add(new Map<String, String>{ 'label' => ed.Discount__r.Name, 'value' => ed.Id, 'percentage' => String.valueOf(ed.Total_Discount_Percent__c) });
        }
        return discountOptions;
    }

    @AuraEnabled
    public static List<Payment_Milestones__c> getPaymentMilestones(String buildingId) {
        List<Payment_Milestones__c> allMilestones = [SELECT Id, Name, Milestone_Event__c, Event_Type__c, Type__c, Months__c FROM Payment_Milestones__c WHERE Active__c = true ORDER BY Months__c ASC];
    
        Map<Id, Date> paymePercentMap = PaymentPlanUtil.getContructionMilestones(buildingId);
    
        List<Payment_Milestones__c> filteredMilestones = new List<Payment_Milestones__c>();
    
        for (Payment_Milestones__c pm : allMilestones) {
            if (pm.Event_Type__c == 'Percentage') {
                if (paymePercentMap.containsKey(pm.Id)) {
                    filteredMilestones.add(pm);
                }
            } else {
                filteredMilestones.add(pm);
            }
        }
    
        return filteredMilestones;
    }

    @AuraEnabled
    public static List<PaymentPlanModification> getOriginalPaymentPlan(String paymentPlanId) {
        List<PaymentPlanModification> modifications = new List<PaymentPlanModification>();
        Map<Id, Date> milestoneDateMap = new Map<Id, Date>();

        if (String.isNotBlank(paymentPlanId)) {
            Id selectedBuildingId = [SELECT Building__c FROM Payment_Plan__c WHERE Id = :paymentPlanId LIMIT 1].Building__c;
            milestoneDateMap = PaymentPlanUtil.getContructionMilestones(String.valueOf(selectedBuildingId));
            if (milestoneDateMap == null) {
                milestoneDateMap = new Map<Id, Date>();
            }
        }
        
        for (Payment_Schedule__c schedule : [SELECT Id, Installment__c, Due_Type__c, Date__c, Percent__c, Payment_Milestone__c, Payment_Milestone__r.Name, Payment_Milestone__r.Type__c, 
                                             Payment_Milestone__r.Months__c, Payment_Milestone__r.Days__c, Payment_Milestone__r.Event_Type__c, Payment_Milestone__r.Milestone_Event__c
                                            FROM Payment_Schedule__c WHERE Payment_Plan__c = :paymentPlanId ORDER BY Installment__c ASC]) {
            PaymentPlanModification mod = new PaymentPlanModification();
            mod.installment = schedule.Installment__c;
            mod.dueType = schedule.Due_Type__c;
            //mod.dueDate = schedule.Date__c;
            mod.percentage = schedule.Percent__c;
            mod.paymentMilestone = schedule.Payment_Milestone__c;
            mod.milestoneType = schedule.Payment_Milestone__r.Type__c;
            mod.months = schedule.Payment_Milestone__r.Months__c;
            mod.dates = schedule.Payment_Milestone__r.Days__c;
            mod.eventType = schedule.Payment_Milestone__r.Event_Type__c;
            mod.milestoneEvent = schedule.Payment_Milestone__r.Milestone_Event__c;

            if (schedule.Payment_Milestone__c != null && milestoneDateMap.containsKey(schedule.Payment_Milestone__c)) {
                if (mod.eventType == 'Percentage' || mod.installment == 'On Completion') {
                    mod.dueDate = milestoneDateMap.get(schedule.Payment_Milestone__c);
                }
            }
            
            if (mod.dueDate == null && mod.installment != 'On Completion') {
                mod.dueDate = PaymentPlanUtil.getdatefromMonth(mod.months);
            }
            modifications.add(mod);
        }

        PaymentPlanUtil.sortAndarrange(modifications);
        
        return modifications;
    }


    public class PaymentPlanModification {
        @AuraEnabled public String installment { get; set; }
        @AuraEnabled public String dueType { get; set; }
        @AuraEnabled public Date dueDate { get; set; }
        @AuraEnabled public Decimal percentage { get; set; }
        @AuraEnabled public String paymentMilestone { get; set; }
        @AuraEnabled public String milestoneType { get; set; }
        @AuraEnabled public String eventType { get; set; }
        @AuraEnabled public String milestoneEvent { get; set; }
        @AuraEnabled public Decimal amount { get; set; }
        @AuraEnabled public Decimal months { get; set; }
        @AuraEnabled public Decimal dates { get; set; }
    }


    @AuraEnabled
    public static Id processSubmit(Deal_Exception_Request__c der, List<DER_Units__c> der_units, 
                                 List<Id> contentDocIds, List<Id> contentVersionIds,
                                   List<String> additionalDocIds, List<String> additionalVersionIds, Id fgrId)
    {
        Savepoint sp = Database.setSavepoint();
        try {
            
            if(der.Account__c != null) {   //K1
                string leadId =getOrCreateLeadFromAccount(der.Account__c);
                if(leadId.Contains('Error')){
                    throw new AuraHandledException(leadId);
                }else{
                    der.Lead__c = leadId;
                }
            }      //K1

            // Set initial status and other default values
            der.Status__c = 'Pending for DER Team Approval';

            List<User> lstUser = [Select Id,Name,Profile.Name,Catogory__c,isActive,
                                  ManagerId,Manager.Profile.Name,Manager.isActive,Department_Division__c,
                                  Manager.ManagerId,Manager.Manager.Profile.Name,Manager.Manager.isActive,  
                                  Manager.Manager.ManagerId,Manager.Manager.Manager.Profile.Name,Manager.Manager.Manager.isActive  
                                  from User where id =: UserInfo.getUserId() limit 1];

            String managerProfile = lstUser[0].ManagerId != null ? lstUser[0].Manager.Profile.Name : null;
            String departDiv = '';

            if(lstUser != null && lstUser.size() > 0) {
                //adarsh | 'Pending for Agency HOD Approval'
                if(lstUser[0].Department_Division__c == 'Agency Team'){
                    if(lstUser[0].ManagerId != null && BookingCreatorConstants.AGENCY_HOD_PROFILE.contains(lstUser[0].Manager.Profile.Name)){
                        der.Sales_VP__c = lstUser[0].ManagerId;
                        der.Status__c = 'Pending for Agency HOD Approval';
                    }
                    departDiv = 'Agency Team';
                }else if(lstUser[0].Catogory__c == 'Indirect Sales' && lstUser[0].ManagerId != null){
                    departDiv = 'Indirect Sales';
                    // TO DO - Check with business Cases for System admins and sales admin submitting for DER approval

                    if((lstUser[0].profile.Name == 'Property Consultant' || lstUser[0].profile.Name == 'Sales Manager' || lstUser[0].profile.Name == 'Sales VP') && lstUser[0].Manager.profile.Name == 'Chief Sales Officer') {
                        der.Status__c = 'Pending for CSO Approval';
                    } else if((lstUser[0].profile.Name == 'Property Consultant' || lstUser[0].profile.Name == 'Sales Manager') && lstUser[0].Manager.profile.Name == 'Sales VP') {
                        der.Status__c = 'Pending for VP Approval';
                    } else if(lstUser[0].profile.Name == 'Property Consultant' && lstUser[0].Manager.profile.Name == 'Sales Manager') {
                        der.Status__c = 'Pending for Director Approval';
                    }
                }else if(lstUser[0].ManagerId != null){
                    if(lstUser[0].Manager.Profile.Name == 'Sales VP' || lstUser[0].Manager.Profile.Name == 'Chief Sales Officer' || BookingCreatorConstants.SALES_VP_PROFILES.contains(lstUser[0].Manager.Profile.Name)){
                        der.Sales_VP__c = lstUser[0].ManagerId; 
                        der.Status__c = 'Pending for VP Approval';
                    } else if(lstUser[0].Manager.ManagerId != null && (lstUser[0].Manager.Manager.Profile.Name == 'Sales VP' || lstUser[0].Manager.Manager.Profile.Name == 'Chief Sales Officer' || BookingCreatorConstants.SALES_VP_PROFILES.contains(lstUser[0].Manager.Manager.Profile.Name))) {
                        der.Director__c = lstUser[0].ManagerId;
                        der.Sales_VP__c = lstUser[0].Manager.ManagerId;
                        der.Status__c = 'Pending for Director Approval';
                    }
                }
            }

            
            if (der.Proof_of_Payment__c == null)    der.Proof_of_Payment__c = 'No';
            
            // Handle Agency Commission logic
            if (der.Agent_Commission__c == 'Yes' && der.Agent_Commission_Percentage__c == null) {
                throw new AuraHandledException('Agent Commission Percentage is required when Agent Commission is Yes');
            }
            
            if (der.Commission_as_Discount_Percentage__c != null && der.Commission_as_Discount_Percentage__c > der.Agent_Commission_Percentage__c) {
                throw new AuraHandledException('Commission as Discount cannot be greater than Agent Commission');
            }

            Map<String, Object> returnMap = new Map<String, Object>();
            returnMap = getUnitInfo(der, der_units);
            der.Total_Discount_Requested__c = (String)returnMap.get('totalDiscountDisplay');
            der.Standard_Discount_Percentage__c = (Decimal)returnMap.get('standardDiscount');
            der.Average_Unit_Discount__c = getTotalDiscount(der_units);

            insert der;

            //if(fgrId != null)   update new Fixed_Guaranteed_Returns__c(Id = fgrId, Deal_Exception_Request__c = der.Id, Project__c = der.Project__c);
                                           
            Set<Id> invIds = new Set<Id>();
                                           

            // Process DER units
            for (DER_Units__c unit : der_units) {
                invIds.add(unit.Inventory__c);
                unit.Deal_Exception_Request__c = der.Id;
            }
            insert der_units;

            List<Inventory__c> inventoryToBeUpdated = new List<Inventory__c>();
            List<DER_Release_Matrix__mdt> lstDRM = [SELECT Id, MasterLabel, Hrs__c FROM DER_Release_Matrix__mdt];

            // Create a map with MasterLabel as the key
            Map<String, DER_Release_Matrix__mdt> derReleaseMatrixByLabel = new Map<String, DER_Release_Matrix__mdt>();

            List<Inventory__c> lstInv = new List<Inventory__c>();
            lstInv = [SELECT Id,Inventory_Status__c,Unit_Name__c,User__c,Generic_Inventory__c,Allocate_end_date_time__c  from Inventory__c where Id in :invIds FOR UPDATE];

            List<String> unavailableUnits = new List<String> ();
            for(Inventory__c inv :lstInv) {
                if(!(inv.Inventory_Status__c.containsIgnoreCase('Available') || (inv.Inventory_Status__c.containsIgnoreCase('Assigned') && inv.User__c == UserInfo.getUserId() ))){ 
                    unavailableUnits.add(inv.Unit_Name__c);
                }
            }

            if(unavailableUnits != null && !unavailableUnits.isEmpty()) { 
                throw new AuraHandledException('Some units are no longer available: ' + String.join(unavailableUnits, ', '));
            }
           
            // Populate the map
            for(DER_Release_Matrix__mdt derRecord : lstDRM) {
                derReleaseMatrixByLabel.put(derRecord.MasterLabel, derRecord);
            }
            Integer releaseHrs = Integer.valueOf(derReleaseMatrixByLabel.get('DER_submission').Hrs__c);
            for(Inventory__c Inv : lstInv){
                Inventory__c  inventoryRec = new Inventory__c();   inventoryRec.id = Inv.id;  inventoryRec.Inventory_Status__c = 'Assigned';
                inventoryRec.User__c = UserInfo.getuserId();   inventoryRec.Generic_Inventory__c = false;
                inventoryRec.Last_Allocated_Date__c = date.today(); inventoryRec.Allocate_start_date_time__c = system.now();
                Integer relesehrs = Integer.valueOf(derReleaseMatrixByLabel.get('DER_submission').Hrs__c);
                DateTime newEndTime = System.now().addHours(releaseHrs);
                if(inv.Allocate_end_date_time__c != null && inv.Allocate_end_date_time__c > newEndTime) {   inventoryRec.Allocate_end_date_time__c = inv.Allocate_end_date_time__c;
                } else {  inventoryRec.Allocate_end_date_time__c = newEndTime;
                }
                inventoryRec.Auto_Release__c = false;inventoryRec.der_assigned_start_time__c =  system.now();
                inventoryRec.der_assigned_end_time__c  = system.now().addHours(relesehrs);  inventoryRec.prior_generic_inv__c = Inv.Generic_Inventory__c;
                inventoryRec.prior_inv_status__c = Inv.Inventory_Status__c; inventoryToBeUpdated.add(inventoryRec);
            }

            if(!inventoryToBeUpdated.isEmpty()){
                try {
                    Database.saveresult[] sr = Database.update(inventoryToBeUpdated, false);
                } catch(Exception e) {
                    System.debug('Exception occurred ::::: '+e.getMessage());
                }
            }

            // Process document links if files were uploaded
            if (contentDocIds != null && !contentDocIds.isEmpty()) {
                linkContentDocuments(der.Id, contentDocIds);
            }

            // Update content versions with document type
            if (contentVersionIds != null && !contentVersionIds.isEmpty()) {
                List<ContentVersion> versions = new List<ContentVersion>();
                for (Id versionId : contentVersionIds) {
                    versions.add(new ContentVersion(
                        Id = versionId,
                        Document_Type__c = 'Proof of Payment'
                    ));
                }
                update versions;
            }

              // Process Additional Documents
            if(additionalDocIds != null && !additionalDocIds.isEmpty()) {
                linkContentDocuments(der.Id, additionalDocIds);
                // Optionally tag these documents with a specific category
                List<ContentVersion> versionsToUpdate = new List<ContentVersion>();
                for(String versionId : additionalVersionIds) {
                    ContentVersion cv = new ContentVersion( Id = versionId, Description = 'Additional Document for DER', Document_Type__c = 'Additional Document' );
                    versionsToUpdate.add(cv);
                }
                if(!versionsToUpdate.isEmpty()) update versionsToUpdate;
            }

            // Create Payment Plan if modifications exist
            if (String.isNotBlank(der.Modified_Payment_Plan_Json__c)) {
               // createModifiedPaymentPlan(der);
            }

                System.debug('derRecord Before>> '+der);
                System.debug('derRecord Dir Before>> '+der.Director__c);
                
                
            Deal_Exception_Request__c dercreted = [Select Id,Name,Token_Amount_Number__c,Agent_Commission_Percentage__c,Commission_as_Discount_Percentage__c,Lead__r.Name,Lead__c,Standard_Discount_Percentage__c,
            Lead__r.LeadSource, //K2
            CreatedBy.Name,Project__c,Project__r.Name,Project__r.Anticipated_Completion_Date__c,Project__r.Anticipated_Handover_Date__c,DP_Split__c,DP_Split_Percentage__c,Agency__r.RecordType.Name,Agency__r.Name,
            CreatedBy.Catogory__c, CreatedBy.Manager.name,CreatedBy.Manager.Manager.name,Total_Discount_Requested__c,Average_Unit_Discount__c,
            Director__c,RM_Remarks__c from Deal_Exception_Request__c where Id =: der.Id LIMIT 1 ];
             if(dercreted.Lead__r.LeadSource =='FTHB'){  //K2
                 dercreted.FTHB__c=true;
            }else{
                dercreted.FTHB__c=false;
            }                                         //K2
            populateDERSummaryFields(dercreted);
            update dercreted;

                // Submit for approval
                submitForApproval(dercreted,departDiv); //adarsh | 26/11/2025
                return der.Id;
        } catch (Exception e) {  //K1
            //Database.rollback(sp);
            string error ='Error in  processSubmit =='+ e.getMessage()+'==ON LINE=='+e.getLineNumber();
            System.debug(LoggingLevel.ERROR, error);
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            throw e;
            //K1
        }
    }


    public static void populateDERSummaryFields(Deal_Exception_Request__c der) {
        Map<String, Object> res = CrmDERSummaryPageController.getDealExceptionRequestSummary(der.Id,true);
        if (res == null || res.isEmpty()) return;

        Map<String, Object> summaryMap = buildDERSummaryMap(der, res);

        res.put('derSummary', summaryMap);

        der.DER_SummeryJSON__c = buildJsonByKeys(res, new List<String>{'derSummary','derUnits'});
        der.OrginalPaymentPlanJSON__c = buildJsonByKeys(res, new List<String>{'originalPaymentPlanSummary','originalPaymentPlan'});
        der.ModifiedPaymentPlanJSON__c = buildJsonByKeys(res, new List<String>{'modifiedPaymentPlanSummary','modifiedPaymentPlan'});
        der.DerJSONUpdated__c = true;

    }



    private static Map<String, Object> buildDERSummaryMap(Deal_Exception_Request__c der, Map<String, Object> res) {
        Map<String, Object> summaryMap = new Map<String, Object>();

        summaryMap.put('anticipatedHandoverDate', der.Project__r?.Anticipated_Handover_Date__c);
        summaryMap.put('anticipatedCompletionDate', der.Project__r?.Anticipated_Completion_Date__c);
      //  summaryMap.put('flyIn', String.isBlank(der.FlyIn__c) ? 'No' : der.FlyIn__c);
        summaryMap.put('dpSplit', String.isBlank(der.DP_Split__c) ? 'No' : der.DP_Split__c);
        summaryMap.put('actualDP', der.DP_Split_Percentage__c);
        summaryMap.put('tokenAmount', der.Token_Amount_Number__c == null ? 0 : der.Token_Amount_Number__c);
        summaryMap.put('totalReqDiscount', der.Total_Discount_Requested__c);
        summaryMap.put('standardDiscount', der.Standard_Discount_Percentage__c);
        summaryMap.put('projectName', der.Project__r?.Name);
        summaryMap.put('buyer', der.Lead__r?.Name);
        summaryMap.put('team', buildTeamString(der));
        summaryMap.put('agencyName', der.Agency__r?.Name);
        summaryMap.put('agencyReqCommision', der.Agent_Commission_Percentage__c);
        summaryMap.put('agencyCommisionasDiscount', der.Commission_as_Discount_Percentage__c);
        summaryMap.put('buyer', der.Lead__r?.Name);

        if (res.containsKey('derUnits')) {
            List<DER_Units__c> units = (List<DER_Units__c>) res.get('derUnits');
            List<Map<String, Object>> processedUnits = processUnits(units, summaryMap);
            res.put('derUnits', processedUnits);

            if (!units.isEmpty() && units[0].Payment_Plan__r != null) {
                summaryMap.put('ppBeforeModification', units[0].Payment_Plan__r.Name);
                if(summaryMap.get('actualDP') == null){
                    summaryMap.put('actualDP', units[0].Payment_Plan__r?.DP_Percentage__c);
                }
            }
        }

        if (res.containsKey('dealExceptionRequest')) {
            Deal_Exception_Request__c derFromMap = (Deal_Exception_Request__c) res.get('dealExceptionRequest');
            summaryMap.put('agencyStandardCommission', calculateAgencyCommission(derFromMap));
        }

        if (res.containsKey('summaryStats') && res.get('summaryStats') instanceof Map<String, Object>) {
            Map<String, Object> stats = (Map<String, Object>) res.get('summaryStats');
            summaryMap.putAll(stats);
        }

        return summaryMap;
    }

    private static String buildTeamString(Deal_Exception_Request__c der) {
        List<String> team = new List<String>();
        if (der.CreatedBy != null) {
            team.add(der.CreatedBy.Name);
            if (der.CreatedBy.Manager != null) team.add(der.CreatedBy.Manager.Name);
            if (der.CreatedBy.Manager?.Manager != null) team.add(der.CreatedBy.Manager.Manager.Name);
        }
        return team.isEmpty() ? 'Error: No Team Info' : String.join(team, ' > ');
    }

    private static List<Map<String, Object>> processUnits(List<DER_Units__c> units, Map<String, Object> summaryMap) {
        List<Map<String, Object>> processed = new List<Map<String, Object>>();
        for (DER_Units__c unit : units) {
            Map<String, Object> unitMap = new Map<String, Object>();

            Decimal commissionAmount = unit.Commission_Amount_DB__c != null ? unit.Commission_Amount_DB__c : (unit.Commission_Amount__c != null ? unit.Commission_Amount__c : 0);
            Decimal commissionOfferedAsDiscount = unit.Commission_Offered_as_Discount_DB__c != null ? unit.Commission_Offered_as_Discount_DB__c : (unit.Commission_Offered_as_Discount__c != null ? unit.Commission_Offered_as_Discount__c : 0);
            Decimal commissionPayoutAmount = unit.Commission_Payout_Amount_DB__c != null ? unit.Commission_Payout_Amount_DB__c : (unit.Commission_Payout_Amount__c != null ? unit.Commission_Payout_Amount__c : 0);
            Decimal sellingPrice = unit.Selling_Price_DB__c != null ? unit.Selling_Price_DB__c : (unit.Selling_Price__c != null ? unit.Selling_Price__c : 0);
            Decimal finalAmount = unit.FinalAmount_DB__c != null ? unit.FinalAmount_DB__c : sellingPrice;
            Decimal grossArea = unit.Inventory__r?.Gross_Area__c != null ? unit.Inventory__r.Gross_Area__c : 0;

            unitMap.put('unitCode', unit.Inventory__r?.Unit_Name__c != null ? unit.Inventory__r.Unit_Name__c : (unit.Inventory__r?.Unit_Code__c != null ? unit.Inventory__r.Unit_Code__c : (unit.Name != null ? unit.Name : 'N/A')));
            unitMap.put('unitType', unit.Inventory__r?.Unit_Type__c != null ? unit.Inventory__r.Unit_Type__c : 'N/A');
            unitMap.put('listPrice', unit.List_Price__c != null ? unit.List_Price__c : 0);
            unitMap.put('furniturePackageName', unit.Furniture_Package__r?.Name != null ? unit.Furniture_Package__r.Name : 'None');
            unitMap.put('furniturePrice', unit.Furniture_Package__r?.Price__c != null ? unit.Furniture_Package__r.Price__c : 0);
            unitMap.put('paymentPlanName', unit.Payment_Plan__r?.Name != null ? unit.Payment_Plan__r.Name : '');
            unitMap.put('grossArea', grossArea);
            unitMap.put('psf', grossArea > 0 ? (unit.List_Price__c != null ? unit.List_Price__c / grossArea : 0) : 0);
            unitMap.put('spsf', grossArea > 0 ? sellingPrice / grossArea : 0);
            unitMap.put('requestedPrice', unit.Requested_Price__c != null ? unit.Requested_Price__c : 0);
            unitMap.put('commissionAmount', commissionAmount);
            unitMap.put('commissionOfferedAsDiscount', commissionOfferedAsDiscount);
            unitMap.put('commissionPayoutAmount', commissionPayoutAmount);
            unitMap.put('sellingPrice', sellingPrice);
            unitMap.put('finalAmount', finalAmount);
           // unitMap.put('unitRec', unit);

            summaryMap.put('totalcommissionPayoutAmount', commissionPayoutAmount + (summaryMap.containsKey('totalcommissionPayoutAmount') ? (Decimal)summaryMap.get('totalcommissionPayoutAmount') : 0));

            processed.add(unitMap);
        }
        return processed;
    }

    private static String buildJsonByKeys(Map<String, Object> sourceMap, List<String> keys) {
        Map<String, Object> result = new Map<String, Object>();
        for (String keyName : keys) {
            if (sourceMap.containsKey(keyName)) {
                result.put(keyName, sourceMap.get(keyName));
            }
        }
        return result.isEmpty() ? null : JSON.serialize(result);
    }

    private static Decimal calculateAgencyCommission(Deal_Exception_Request__c der) {
        if (der?.Agency__r?.RecordType?.Name == null) return 0;
        switch on der.Agency__r.RecordType.Name {
            when 'Corporate' { return Decimal.valueOf(Label.Agency_Corperate_Commision); }
            when 'Individual' { return Decimal.valueOf(Label.Agency_Individual_Commission); }
            when else { return 0; }
        }
    }


    public static Map<String, Object> getUnitInfo(Deal_Exception_Request__c derUnit, List<DER_Units__c> der_units) {
        Map<String, Object> returnMap = new Map<String, Object>();
        Set<Id> paymentPlanIds = new Set<Id>();
    
        for (DER_Units__c unit : der_units) {
            if (unit.Payment_Plan__c != null) {
                paymentPlanIds.add(unit.Payment_Plan__c);
            }
        }
    
        List<Eligible_Discount__c> eligibleDiscounts = new List<Eligible_Discount__c>();
        if (!paymentPlanIds.isEmpty()) {
            eligibleDiscounts = [
                SELECT Id, Total_Discount_Percent__c, Payment_Plan__c
                FROM Eligible_Discount__c WHERE Payment_Plan__c IN :paymentPlanIds AND RecordType.DeveloperName = 'Standard_Discounts'  AND Status__c = 'Active'
            ];
        }

        Eligible_Discount__c eligibleDiscount = eligibleDiscounts.isEmpty() ? null : eligibleDiscounts[0];

        returnMap.put('totalDiscountDisplay', getTotalDiscountDisplay(derUnit, der_units, eligibleDiscount));
        returnMap.put('standardDiscount', getStandardDiscount(eligibleDiscount));
        return returnMap;
    }

    public static Decimal getStandardDiscount(Eligible_Discount__c eligibleDiscount) {
        try {
            if (eligibleDiscount != null) {
                Decimal discountValue = eligibleDiscount.Total_Discount_Percent__c != null? eligibleDiscount.Total_Discount_Percent__c : 0;
                return discountValue.setScale(2);
            }
            return 0.00;
        } catch (Exception e) {
            System.debug('Error in getStandardDiscount: ' + e.getMessage());
            return 0.00;
        }
    }

    public static Decimal getTotalDiscount(List<DER_Units__c> der_units ) {
        try {

            Decimal totalPrice = 0;
            Decimal totalRqPrice = 0;

            if (der_units!= null && !der_units.isEmpty()) {
                for (DER_Units__c unit : der_units) {
                    totalPrice += unit.List_Price__c != null ? unit.List_Price__c : 0;
                    totalRqPrice += unit.Requested_Price__c != null ? unit.Requested_Price__c : 0;
                }
            }

            Decimal totalDiscountRequestedValue = (totalPrice > 0)  ? ((totalPrice - totalRqPrice) / totalPrice * 100)  : 0;
            return totalDiscountRequestedValue.setScale(2);

        } catch (Exception e) {
            System.debug('Error in getTotalDiscountDisplay: ' + e.getMessage());
            return 0;
        }

    }

    /**
     * Calculates and returns a formatted discount summary string
     * same as the LWC getTotalDiscountDisplay() JS derSubSummery logic.
     *
     * @param derUnit Deal_Exception_Request__c record with DER_Units__r populated
     * @param eligibleDiscounts List of Eligible_Discount__c related to its Payment Plans
     * @return Formatted discount display string
     */
    public static String getTotalDiscountDisplay( Deal_Exception_Request__c derUnit,  List<DER_Units__c> der_units, Eligible_Discount__c eligibleDiscount ) {
        try {
            Decimal standardDiscountValue = 0;
            if (eligibleDiscount != null) {
                standardDiscountValue = eligibleDiscount.Total_Discount_Percent__c != null ? eligibleDiscount.Total_Discount_Percent__c : 0;
            }

            Decimal totalDiscountRequestedValue = getTotalDiscount(der_units);

            Decimal passback = derUnit.Commission_as_Discount_Percentage__c != null ? derUnit.Commission_as_Discount_Percentage__c : 0;

            Decimal totalPercent = totalDiscountRequestedValue + passback;

            Decimal extra = totalPercent - (standardDiscountValue + passback);
            if (extra < 0) extra = 0;

            List<String> parts = new List<String>();

            if (standardDiscountValue > 0 && totalPercent < standardDiscountValue) {
                parts.add(
                    String.valueOf(totalDiscountRequestedValue.setScale(2)) + '% out of ' +
                    String.valueOf(standardDiscountValue.setScale(2)) + '% standard on PP'
                );
            } else if (standardDiscountValue > 0) {
                parts.add(String.valueOf(standardDiscountValue.setScale(2)) + '% standard on PP');
            }

            if (passback > 0) parts.add(String.valueOf(passback.setScale(2)) + '% passback');
            if (extra > 0) parts.add(String.valueOf(extra.setScale(2)) + '% extra');

            String totalPercentStr = String.valueOf(totalPercent.setScale(2)) + '%';
            if ((parts.size() == 1 && parts[0].contains('extra')) || parts.isEmpty()) {
                return totalPercentStr;
            } else {
                return totalPercentStr + ' (' + String.join(parts, ' + ') + ')';
            }
        } catch (Exception e) {
            System.debug('Error in DiscountUtils.getTotalDiscountDisplay: ' + e.getMessage());
            return 'Error';
        }
    }

    /**
     * Method to create Lead from Account when no existing Lead is found
     * @param accountId - Id of the Account to create Lead from
     * @return Id - Id of the created or existing Lead
     */
    @AuraEnabled
    public static Id getOrCreateLeadFromAccount(Id accountId) {
        try {
            // Get the Account record with all fields we need
            Account acc = [SELECT Id, RecordType.Name, RecordType.DeveloperName, FirstName, LastName, Name, Arabic_First_Name__c, Middle_Name__c, MiddleName, Arabic_Last_Name__c, Mobile_Country_Code__c, Mobile_Number__c, Email_Address__c, Nationality__c, UAE_Residence__c, Passport_Number__c, 
                          Passport_Expiry_Date__c, Passport_Issue_Date__c, National_ID__c, National_ID_Expiry_Date__c, National_ID_Issue_Date__c, Country_of_Residence__c, Country_of_Registration__c, Platform_Source__c, Remarks__c, Authorized_Person_Designation__c, Company_Registration_Date__c, Trade_License_Number__c, Trade_License_Expiry_Date__c
                          FROM Account WHERE Id = :accountId LIMIT 1];
            System.debug('acc ==>' + JSON.serialize(acc));
            // Format the mobile number to meet validation requirements
            String formattedMobile = formatMobileNumber(acc.Mobile_Number__c);
            string mobileCountryCode; //K1
            mobileCountryCode =acc.Mobile_Country_Code__c!=null?acc.Mobile_Country_Code__c:Null; //K1
            String emailAddress = acc.Email_Address__c!=null?acc.Email_Address__c:Null; //K1
            Set<String> excludedStatus = new Set<String> {'Closed Won','Disqualified','Closed Lost'};
                Set<String> allowedRecordTypes = new Set<String> {'Person_Lead', 'Business_Lead'};
            
            // Check for existing Leads by mobile or email
            List<Lead> existingLeads = new List<Lead>();
            if (formattedMobile != null || acc.Email_Address__c != null) {
                String query = 'SELECT Id FROM Lead WHERE ';
                List<String> conditions = new List<String>();
                if (formattedMobile != null) {
                    conditions.add('MobilePhone = :formattedMobile');
                }
                if (acc.Email_Address__c != null) {
                    conditions.add('Email = :emailAddress');
                }
                query += '(' + String.join(conditions, ' AND ') + ')';    //K1
                if(mobileCountryCode!=null){
                    query += ' AND Mobile_Country_Code__c =: mobileCountryCode ';
                }                                                                   //K1
                query += ' AND RecordType.DeveloperName IN :allowedRecordTypes';
                query += ' AND Status NOT IN :excludedStatus LIMIT 1';
                
                existingLeads = Database.query(query);
            }
            System.debug('existingLeads ==>' + JSON.serialize(existingLeads));
            // If we found an existing Lead by mobile or email, return it
            if (!existingLeads.isEmpty()) {
                return existingLeads[0].Id;
            }
            
            // Create new Lead
            Lead newLead = new Lead();
            // Map common fields regardless of record type
            newLead.FirstName = acc.FirstName;
            newLead.LastName = acc.LastName != null ? acc.LastName : '';
            newLead.Middle_Name__c = acc.Middle_Name__c;
            newLead.MiddleName = acc.MiddleName;
            newLead.Arabic_First_Name__c = acc.Arabic_First_Name__c;
            newLead.Arabic_Last_Name__c = acc.Arabic_Last_Name__c;
            newLead.Email = acc.Email_Address__c;
            newLead.MobilePhone = formattedMobile; // Use the formatted mobile
            newLead.Mobile_Country_Code__c = acc.Mobile_Country_Code__c;
            newLead.Nationality__c = acc.Nationality__c;
            newLead.UAE_Resident__c = acc.UAE_Residence__c;
            newLead.Passport__c = acc.Passport_Number__c;
            newLead.Passport_Expiry_Date__c = acc.Passport_Expiry_Date__c;
            newLead.Passport_Issue_Date__c = acc.Passport_Issue_Date__c;
            newLead.National_Id__c = acc.National_ID__c;
            newLead.National_Id_Expiry_Date__c = acc.National_ID_Expiry_Date__c;
            newLead.National_ID_Issue_Date__c = acc.National_ID_Issue_Date__c;
            newLead.Country_of_Residence__c = acc.Country_of_Residence__c;
            newLead.Platform_Source__c = acc.Platform_Source__c;
            newLead.Remarks_Box__c = acc.Remarks__c;
            
            // Set account relationship
            newLead.Account__c = accountId;
            
            // Set Lead RecordType based on Account record type
            String accRecordTypeName = acc.RecordType.Name;
            // Get the record type for leads
            Id businessLeadRecordTypeId = Schema.SObjectType.Lead.getRecordTypeInfosByName().get('Business Lead').getRecordTypeId();
            Id personLeadRecordTypeId = Schema.SObjectType.Lead.getRecordTypeInfosByName().get('Person Lead').getRecordTypeId();
            
            if (accRecordTypeName != null) {
                // Map record type to Lead record type
                if (accRecordTypeName == 'Person Account') {
                    newLead.RecordTypeId = personLeadRecordTypeId;
                    // For Person Account, ensure we have a company name (required for Lead)
                    // newLead.Company = acc.LastName != null ? acc.LastName + ' Company' : 'Personal Account';
                } else if (accRecordTypeName == 'Business Account') {
                    newLead.RecordTypeId = businessLeadRecordTypeId;
                    // Set Company-specific fields
                    if (acc.Name != null) {
                        newLead.Company = acc.Name;
                    } else {
                        // Company field is required for Lead, set a default if not available
                        newLead.Company = 'Business Account';
                    }
                    newLead.Company_Registration_Date__c = acc.Company_Registration_Date__c;
                    newLead.Country_of_Registration__c = acc.Country_of_Registration__c;
                    newLead.Trade_License_Number__c = acc.Trade_License_Number__c;
                    newLead.Trade_License_Expiry_Date__c = acc.Trade_License_Expiry_Date__c;
                    newLead.Authorized_Person_Designation__c = acc.Authorized_Person_Designation__c;
                } else {
                    // Default handling for any other record types
                    newLead.RecordTypeId = businessLeadRecordTypeId;
                    newLead.Company = acc.Name != null ? acc.Name : '';
                }
            } else {
                // Default to Business Lead if no record type is specified
                newLead.RecordTypeId = businessLeadRecordTypeId;
                newLead.Company = acc.Name != null ? acc.Name : '';
            }
             System.debug('newLead ==>' + JSON.serialize(newLead));
            // Set status to qualified as in the example
            newLead.Status = 'Qualified';
            // Insert the new Lead
            insert newLead;
            
            return newLead.Id;
        } catch (Exception e) {
            string error ='Error creating Lead from Account==' + e.getMessage()+'==ON LINE=='+e.getLineNumber();
            System.debug(LoggingLevel.ERROR, error);
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            return error;
        }
    }

    // Helper method to format mobile numbers to meet validation requirements
    private static String formatMobileNumber(String mobileNumber) {
        if(mobileNumber == null) return null;
        // Remove all non-digit characters                                         //K1
        String cleanNumber = mobileNumber.replaceAll('//D', ''); //'[^0-9]'
        // Ensure starts with non-zero digit
        /* if(cleanNumber.length() > 0 && cleanNumber.substring(0, 1) == '0') {
            cleanNumber = '5' + cleanNumber; // Add a non-zero digit (using 5 as an example)
        }
        // Ensure at least 8 digits
        while(cleanNumber.length() > 0 && cleanNumber.length() < 8) {
            cleanNumber = cleanNumber + '1'; // Append digits to reach minimum length
}*/
        if(cleanNumber.length() >5){
            return  cleanNumber;
        }else{
            return null;  
        }
    }                            //K1

  
    //Commented by Arundhati on 18-feb-2025 after confirmation from Mosib khan
    private static void submitForApproval(Deal_Exception_Request__c der,String departDiv) {
        Id derId = der.Id;
        Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
        req.setComments(der.RM_Remarks__c);
        req.setObjectId(derId);

        System.debug('derRecord >> '+der);
        System.debug('derRecord Dir >> '+der.Director__c);

        if(departDiv == 'Agency Team'){
            req.setProcessDefinitionNameOrId(BookingCreatorConstants.DER_APPROVAL_NAME_AGENCY_HOD);
        }else if(departDiv == 'Indirect Sales'){
            req.setProcessDefinitionNameOrId(BookingCreatorConstants.DER_INDIRECT_APPROVAL_PROCESS_API_NAME);
        }else{
            if(der.Director__c != null){
                req.setProcessDefinitionNameOrId(System.Label.DER_Aproval_Name);
            }
            else{
                req.setProcessDefinitionNameOrId(System.Label.DER_Aproval_Name_without);
            }
        }
        
        req.setSkipEntryCriteria(true);
        Approval.process(req);
    }

    //Commented by Arundhati on 18-feb-2025 after confirmation from Mosib khan

    @AuraEnabled
    public static Map<String, Object> getMilestonesByType(String dueType) {
        Map<String, Object> response = new Map<String, Object>();
        try {
            List<Map<String, String>> options = new List<Map<String, String>>();
            for (Payment_Milestones__c milestone : [SELECT Id, Milestone_Event__c FROM Payment_Milestones__c WHERE Type__c = :dueType AND Active__c = true]) {
                options.add(new Map<String, String>{
                    'label' => milestone.Milestone_Event__c,
                    'value' => milestone.Id
                });
            }
            response.put('options', options);
            response.put('success', true);
        } catch (Exception e) {
            response.put('success', false);
            response.put('error', e.getMessage());
        }
        return response;
    }

    private static void linkContentDocuments(Id recordId, List<String> contentDocIds) {
        List<ContentDocumentLink> links = new List<ContentDocumentLink>();
        
        for(String docId : contentDocIds) {
            ContentDocumentLink link = new ContentDocumentLink();
            link.ContentDocumentId = docId;
            link.LinkedEntityId = recordId;
            link.ShareType = 'V'; // V = Viewer
            links.add(link);
        }
        
        if(!links.isEmpty()) {
            insert links;
        }
    }

    public class CustomException extends Exception {}
}