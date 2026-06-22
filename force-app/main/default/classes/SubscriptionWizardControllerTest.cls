@IsTest
private class SubscriptionWizardControllerTest {
    @TestSetup
    static void setupData() {
        AI_Model__c model = new AI_Model__c(
            Name = 'GPT-4o',
            Provider__c = 'OpenAI',
            Model_Identifier__c = 'gpt-4o',
            Status__c = 'Active',
            Description__c = 'General-purpose multimodal model.'
        );
        insert model;

        Subscription_Plan__c plan = new Subscription_Plan__c(
            Name = 'Enterprise',
            AI_Model__c = model.Id,
            Price__c = 499.00,
            Monthly_Token_Limit__c = 10000000,
            Requests_Per_Minute__c = 500,
            Billing_Period__c = 'Monthly',
            Support_Tier__c = 'Enterprise',
            Storage_Limit_MB__c = 5120,
            Max_Context_Tokens__c = 128000,
            Is_Active__c = true
        );
        insert plan;

        License__c license = new License__c(
            Name = 'EU AI Act Compliance',
            License_Code__c = 'EU-AI-001',
            License_Type__c = 'Regulatory',
            Issuing_Authority__c = 'EU Commission'
        );
        insert license;

        insert new Product_License_Requirement__c(
            AI_Model__c = model.Id,
            License__c = license.Id,
            Is_Required__c = true,
            Minimum_Subscription_Tier__c = 'Enterprise',
            Requirement_Notes__c = 'Required for EU deployments.'
        );

        insert new Product_License_Requirement__c(
            AI_Model__c = model.Id,
            License__c = license.Id,
            Is_Required__c = false,
            Requirement_Notes__c = 'Optional for all tiers.'
        );
    }

    @IsTest
    static void getActiveModels_returnsActiveCatalog() {
        Test.startTest();
        List<SubscriptionWizardController.ModelOption> models = SubscriptionWizardController.getActiveModels();
        Test.stopTest();

        System.assertEquals(1, models.size(), 'Expected one active model.');
        System.assertEquals('GPT-4o', models[0].name);
    }

    @IsTest
    static void getPlansForModel_returnsActivePlans() {
        Id modelId = [SELECT Id FROM AI_Model__c LIMIT 1].Id;

        Test.startTest();
        List<SubscriptionWizardController.PlanOption> plans = SubscriptionWizardController.getPlansForModel(modelId);
        Test.stopTest();

        System.assertEquals(1, plans.size(), 'Expected one active plan.');
        System.assertEquals('Enterprise', plans[0].name);
    }

    @IsTest
    static void getLicenseRequirements_filtersByTier() {
        Id modelId = [SELECT Id FROM AI_Model__c LIMIT 1].Id;

        Test.startTest();
        List<SubscriptionWizardController.LicenseLineItem> enterpriseItems =
            SubscriptionWizardController.getLicenseRequirements(modelId, 'Enterprise', 'Enterprise');
        List<SubscriptionWizardController.LicenseLineItem> standardItems =
            SubscriptionWizardController.getLicenseRequirements(modelId, 'Standard', 'Standard');
        Test.stopTest();

        System.assertEquals(2, enterpriseItems.size(), 'Enterprise should include tier-specific and global items.');
        System.assertEquals(1, standardItems.size(), 'Standard should only include global items.');
    }

    @IsTest
    static void createSubscription_createsRecord() {
        Account account = new Account(Name = 'Acme Robotics');
        insert account;

        Subscription_Plan__c plan = [SELECT Id FROM Subscription_Plan__c LIMIT 1];

        SubscriptionWizardController.SubscriptionInput input = new SubscriptionWizardController.SubscriptionInput();
        input.accountId = account.Id;
        input.planId = plan.Id;
        input.startDate = Date.today();
        input.endDate = Date.today().addMonths(12);
        input.autoRenew = true;
        input.status = 'Active';

        Test.startTest();
        Id subscriptionId = SubscriptionWizardController.createSubscription(input);
        Test.stopTest();

        Customer_Subscription__c subscription = [
            SELECT Account__c, Subscription_Plan__c, Status__c, Tokens_Used_This_Period__c
            FROM Customer_Subscription__c
            WHERE Id = :subscriptionId
        ];

        System.assertEquals(account.Id, subscription.Account__c);
        System.assertEquals(plan.Id, subscription.Subscription_Plan__c);
        System.assertEquals('Active', subscription.Status__c);
        System.assertEquals(0, subscription.Tokens_Used_This_Period__c);
    }

    @IsTest
    static void createSubscription_rejectsInvalidDates() {
        Account account = new Account(Name = 'Invalid Dates Inc');
        insert account;

        Subscription_Plan__c plan = [SELECT Id FROM Subscription_Plan__c LIMIT 1];

        SubscriptionWizardController.SubscriptionInput input = new SubscriptionWizardController.SubscriptionInput();
        input.accountId = account.Id;
        input.planId = plan.Id;
        input.startDate = Date.today();
        input.endDate = Date.today().addDays(-1);

        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            SubscriptionWizardController.createSubscription(input);
        } catch (Exception ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Expected validation exception for invalid end date.');
    }

    @IsTest
    static void matchesTier_handlesBlankAndCaseInsensitiveValues() {
        System.assert(
            SubscriptionWizardController.matchesTier(null, 'Enterprise', 'Enterprise'),
            'Blank tier should match all plans.'
        );
        System.assert(
            SubscriptionWizardController.matchesTier('enterprise', 'Enterprise', 'Standard'),
            'Tier matching should be case-insensitive.'
        );
        System.assert(
            !SubscriptionWizardController.matchesTier('Enterprise', 'Standard', 'Standard'),
            'Non-matching tier should be excluded.'
        );
    }
}
