/******************************************************************************************************************************
 * Classname        : LeadAssignmentService
 * TestClasses      : 
 * Author           : deepak.patil@dxfuturetech.com
 * ==================================================================================================================
 * ver      Date            Author              Description
 * 1.0      06-Sep-2024     Deepak Patil        Service class created to Run Lead Assignment Rule Engine
 *******************************************************************************************************************************/
public class LeadAssignmentService {
    
    public static  Map<String, Set<Id>> assignLeadsToQueue(List<Lead> leads) {
     
        List<Lead_Assignments_Rules__c> rules = [SELECT Id, Sequence__c, Preferred_Language__c,Record_Type__c, Lead_Source__c, Priority__c, Assignment_Pool__c, Evaluation_Logic__c FROM Lead_Assignments_Rules__c WHERE Active__c =TRUE ORDER BY Sequence__c ASC];
        System.debug('rules ==>'+ JSON.serialize(rules));

        Map<String, Set<Id>> queueWithLeadIdSet = new Map<String, Set<Id>> ();
        for (Lead lead :leads) {
            for (Lead_Assignments_Rules__c rule : rules) {
              
                Map<String, String> fieldValuesMap = new Map<String, String>{
                    'Preferred_Language__c' => lead.Preferred_Language__c,
                    'LeadSource' => lead.LeadSource,
                    'Priority__c' => lead.Priority__c,
                    'Record_Type__c'=>lead.Record_Type__c
                };
                
                if (evaluateComplexLogic(fieldValuesMap, rule.Evaluation_Logic__c, rule) && rule.Assignment_Pool__c != 'Default_Queue') {
                    System.debug('Inside evaluateComplexLogic' + rule.Assignment_Pool__c);
                    if (!queueWithLeadIdSet.containsKey(rule.Assignment_Pool__c)) {
                        queueWithLeadIdSet.put(rule.Assignment_Pool__c, new Set<Id>());
                    }
                    queueWithLeadIdSet.get(rule.Assignment_Pool__c).add(lead.Id);
                    break;
                } else if(rule.Assignment_Pool__c == 'Default_Queue') {
                    if (!queueWithLeadIdSet.containsKey(rule.Assignment_Pool__c)) {
                        queueWithLeadIdSet.put(rule.Assignment_Pool__c, new Set<Id>());
                    }
                    queueWithLeadIdSet.get(rule.Assignment_Pool__c).add(lead.Id);
                    break;
                }
            }
        }
        return queueWithLeadIdSet;
    }
    
    public static Boolean evaluateComplexLogic(Map<String, String> fieldValuesMap, String evaluationLogic, Lead_Assignments_Rules__c rule) {
        String logic = replacePlaceholdersWithValues(fieldValuesMap, evaluationLogic, rule);
        System.debug('LOGIC ==>'+ logic);
        return ApexExpressionParser.evaluateExpression(logic);
    }

    public static String replacePlaceholdersWithValues(Map<String, String> fieldValuesMap, String evaluationLogic, Lead_Assignments_Rules__c rule) {
      if(evaluationLogic == null) return 'False';
      
        Map<String, String> ruleValuesMap = new Map<String, String> {
            'Preferred_Language__c' => rule.Preferred_Language__c,
            'LeadSource' => rule.Lead_Source__c,
            'Priority__c' => rule.Priority__c,
            'Record_Type__c' => rule.Record_Type__c
        };

        for (String fieldName : ruleValuesMap.keySet()) {
            String ruleValue = ruleValuesMap.get(fieldName);
            String leadValue = fieldValuesMap.get(fieldName);

            Set<String> leadValues = new Set<String> ();
            
            if (ruleValue != null && leadValue != null) {
                Boolean isMatch = false;
                if(leadValue.contains(';')) {
                    leadValues = new Set<String>(leadValue.split(';'));
                }

                if (ruleValue.contains(';') || leadValue.contains(';')) {
                    Set<String> ruleValues = new Set<String>(ruleValue.split(';'));           
                    if(leadValues.isEmpty()) {
                        isMatch = ruleValues.contains(leadValue) ? true : false; 
                    } else {
                        isMatch = ruleValues.containsAll(leadValues);
                    }
                } else if (ruleValue.equals(leadValue)) {
                    isMatch = true;
                }
                evaluationLogic = evaluationLogic.replace(fieldName, isMatch ? 'TRUE' : 'FALSE');
            } else if(leadValue == null) {
                System.debug('evaluationLogic ==>'+ evaluationLogic);
                evaluationLogic = evaluationLogic.replace(fieldName, 'FALSE');
            }
        }
        return evaluationLogic;
    }
}