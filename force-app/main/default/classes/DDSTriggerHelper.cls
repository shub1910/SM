/**
 * @Name         : DDSTriggerHelper
 * @Description  : Helper class for DDS__c trigger automation.
 *                 NOTE (Modified by Akshay - 04 Jun 2026):
 *                 Receipt creation from DDS trigger has been removed as part of the
 *                 DDS flow redesign. DDS records are now created directly by
 *                 FinanceExcelFileUploadController.uploadDDSStatement() and linked
 *                 to Sales Booking, Customer Unit, and Payment Line Item at creation time.
 *                 This class is retained as a stub for future use.
 * @Author       : Akshay Khairnar
 * @Created On   : 28 May, 2026
 * @Modification Log :
 *==============================================================================
 * Ver | Date          | Author          | Modification
 *==============================================================================
 * 1.0 | 28 May, 2026  | Akshay Khairnar | Initial Version
 * 2.0 | 04 Jun, 2026  | Akshay Khairnar | Removed receipt creation logic - DDS redesign
 **/
// Modified by Akshay - DDSTriggerHelper retained as stub; receipt logic removed per new DDS flow
public without sharing class DDSTriggerHelper {

    public static void handleAfterInsert(List<DDS__c> newList) {
        List<String> unitIds = new List<String>();
        for (DDS__c dds : newList) {
            if (dds.Customer_Unit__c != null) {
                unitIds.add(dds.Customer_Unit__c);
            }
        }
        if (!unitIds.isEmpty()) {
            if (!System.isFuture() && !System.isBatch()) {
                CustomerUnitUtility.UpdateUnitFinanaceData(unitIds, true);
            }
        }
    }
    
    public static void handleAfterUpdate(List<DDS__c> newList, Map<Id, DDS__c> oldMap) {
        System.debug('--- DDSTriggerHelper handleAfterUpdate START ---');
        System.debug('newList size: ' + newList.size());
        
        List<Payment_Line_Item__c> plisToUpdate = new List<Payment_Line_Item__c>();
        List<String> unitIds = new List<String>();
        
        for (DDS__c dds : newList) {
            System.debug('Processing DDS: ' + dds.Id + ' with Status: ' + dds.DDS_Status__c);
            System.debug('Old Status: ' + oldMap.get(dds.Id).DDS_Status__c);
            System.debug('PLI ID: ' + dds.Payment_Line_Item__c);
            
            // Check if status changed to Cancelled
            if (dds.DDS_Status__c == 'Cancelled' && oldMap.get(dds.Id).DDS_Status__c != 'Cancelled' && dds.Payment_Line_Item__c != null) {
                System.debug('Conditions met! Adding PLI to update list.');
                plisToUpdate.add(new Payment_Line_Item__c(
                    Id = dds.Payment_Line_Item__c,
                    DDS_Created__c = false
                ));
            }
            
            if (dds.Customer_Unit__c != null && (dds.Claimed_Amount__c != oldMap.get(dds.Id).Claimed_Amount__c || dds.DDS_Status__c != oldMap.get(dds.Id).DDS_Status__c)) {
                unitIds.add(dds.Customer_Unit__c);
            }
        }
        
        System.debug('plisToUpdate size: ' + plisToUpdate.size());
        
        if (!plisToUpdate.isEmpty()) {
            update plisToUpdate;
            System.debug('PLIs updated successfully.');
        }
        
        if (!unitIds.isEmpty()) {
            if (!System.isFuture() && !System.isBatch()) {
                CustomerUnitUtility.UpdateUnitFinanaceData(unitIds, true);
            }
        }
    }
}