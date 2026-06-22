import { LightningElement, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord } from 'lightning/uiRecordApi';
import ACCOUNT_NAME from '@salesforce/schema/Account.Name';
import getActiveModels from '@salesforce/apex/SubscriptionWizardController.getActiveModels';
import getPlansForModel from '@salesforce/apex/SubscriptionWizardController.getPlansForModel';
import getLicenseRequirements from '@salesforce/apex/SubscriptionWizardController.getLicenseRequirements';
import createSubscription from '@salesforce/apex/SubscriptionWizardController.createSubscription';

const STEPS = [
    { label: 'Account & Model', value: 'account-model' },
    { label: 'Plan', value: 'plan' },
    { label: 'Details', value: 'details' },
    { label: 'Review', value: 'review' }
];

const STATUS_OPTIONS = [
    { label: 'Trial', value: 'Trial' },
    { label: 'Active', value: 'Active' },
    { label: 'Suspended', value: 'Suspended' },
    { label: 'Cancelled', value: 'Cancelled' }
];

const LICENSE_COLUMNS = [
    { label: 'License', fieldName: 'licenseName', type: 'text' },
    { label: 'Code', fieldName: 'licenseCode', type: 'text' },
    { label: 'Type', fieldName: 'licenseType', type: 'text' },
    {
        label: 'Required',
        fieldName: 'isRequired',
        type: 'boolean',
        cellAttributes: { alignment: 'center' }
    },
    { label: 'Minimum Tier', fieldName: 'minimumTier', type: 'text' },
    { label: 'Notes', fieldName: 'requirementNotes', type: 'text', wrapText: true }
];

export default class SubscriptionWizard extends NavigationMixin(LightningElement) {
    steps = STEPS;
    statusOptions = STATUS_OPTIONS;
    licenseColumns = LICENSE_COLUMNS;

    currentStep = 'account-model';
    isLoading = false;
    isSubmitting = false;

    @track models = [];
    @track plans = [];
    @track licenseLineItems = [];

    selectedAccountId;
    selectedAccountName;
    selectedModelId;
    selectedPlanId;

    startDate;
    endDate;
    autoRenew = true;
    status = 'Active';

    selectedModel;
    selectedPlan;

    @wire(getActiveModels)
    wiredModels({ data, error }) {
        if (data) {
            this.models = data;
        } else if (error) {
            this.showError('Unable to load AI models.', error);
        }
    }

    @wire(getRecord, { recordId: '$selectedAccountId', fields: [ACCOUNT_NAME] })
    wiredAccount({ data, error }) {
        if (data) {
            this.selectedAccountName = data.fields.Name.value;
        } else if (error) {
            this.selectedAccountName = null;
        }
    }

    get currentStepIndex() {
        return STEPS.findIndex((step) => step.value === this.currentStep);
    }

    get isFirstStep() {
        return this.currentStepIndex === 0;
    }

    get isLastStep() {
        return this.currentStepIndex === STEPS.length - 1;
    }

    get isAccountModelStep() {
        return this.currentStep === 'account-model';
    }

    get isPlanStep() {
        return this.currentStep === 'plan';
    }

    get isDetailsStep() {
        return this.currentStep === 'details';
    }

    get isReviewStep() {
        return this.currentStep === 'review';
    }

    get hasModels() {
        return this.models.length > 0;
    }

    get hasPlans() {
        return this.plans.length > 0;
    }

    get hasLicenseLineItems() {
        return this.licenseLineItems.length > 0;
    }

    get canProceed() {
        switch (this.currentStep) {
            case 'account-model':
                return Boolean(this.selectedAccountId && this.selectedModelId);
            case 'plan':
                return Boolean(this.selectedPlanId);
            case 'details':
                return Boolean(this.startDate);
            default:
                return true;
        }
    }

    get isNextDisabled() {
        return !this.canProceed;
    }

    get modelCards() {
        return this.models.map((model) => ({
            ...model,
            cardClass:
                model.id === this.selectedModelId
                    ? 'selection-card selection-card_selected'
                    : 'selection-card'
        }));
    }

    get planCards() {
        return this.plans.map((plan) => ({
            ...plan,
            cardClass:
                plan.id === this.selectedPlanId
                    ? 'selection-card selection-card_selected'
                    : 'selection-card'
        }));
    }

    get formattedPrice() {
        if (!this.selectedPlan?.price) {
            return '—';
        }
        return new Intl.NumberFormat(undefined, {
            style: 'currency',
            currency: 'USD'
        }).format(this.selectedPlan.price);
    }

    get formattedTokenLimit() {
        if (!this.selectedPlan?.monthlyTokenLimit) {
            return '—';
        }
        return new Intl.NumberFormat().format(this.selectedPlan.monthlyTokenLimit);
    }

    get reviewEndDate() {
        return this.endDate || '—';
    }

    get reviewAutoRenew() {
        return this.autoRenew ? 'Yes' : 'No';
    }

    handleAccountChange(event) {
        this.selectedAccountId = event.detail.recordId;
    }

    handleModelSelect(event) {
        const modelId = event.currentTarget.dataset.id;
        this.selectedModelId = modelId;
        this.selectedModel = this.models.find((model) => model.id === modelId);
        this.selectedPlanId = null;
        this.selectedPlan = null;
        this.plans = [];
        this.licenseLineItems = [];
        this.loadPlans();
    }

    handlePlanSelect(event) {
        const planId = event.currentTarget.dataset.id;
        this.selectedPlanId = planId;
        this.selectedPlan = this.plans.find((plan) => plan.id === planId);
        this.loadLicenseRequirements();
    }

    handleStartDateChange(event) {
        this.startDate = event.detail.value;
    }

    handleEndDateChange(event) {
        this.endDate = event.detail.value;
    }

    handleAutoRenewChange(event) {
        this.autoRenew = event.target.checked;
    }

    handleStatusChange(event) {
        this.status = event.detail.value;
    }

    handlePrevious() {
        const previousStep = STEPS[this.currentStepIndex - 1];
        if (previousStep) {
            this.currentStep = previousStep.value;
        }
    }

    async handleNext() {
        if (!this.canProceed) {
            return;
        }

        if (this.currentStep === 'details') {
            await this.loadLicenseRequirements();
        }

        const nextStep = STEPS[this.currentStepIndex + 1];
        if (nextStep) {
            this.currentStep = nextStep.value;
        }
    }

    async handleSubmit() {
        this.isSubmitting = true;

        try {
            const subscriptionId = await createSubscription({
                input: {
                    accountId: this.selectedAccountId,
                    planId: this.selectedPlanId,
                    startDate: this.startDate,
                    endDate: this.endDate || null,
                    autoRenew: this.autoRenew,
                    status: this.status
                }
            });

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Subscription created',
                    message: 'The customer subscription was created successfully.',
                    variant: 'success'
                })
            );

            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: subscriptionId,
                    objectApiName: 'Customer_Subscription__c',
                    actionName: 'view'
                }
            });
        } catch (error) {
            this.showError('Unable to create subscription.', error);
        } finally {
            this.isSubmitting = false;
        }
    }

    async loadPlans() {
        if (!this.selectedModelId) {
            return;
        }

        this.isLoading = true;

        try {
            this.plans = await getPlansForModel({ modelId: this.selectedModelId });
        } catch (error) {
            this.showError('Unable to load subscription plans.', error);
        } finally {
            this.isLoading = false;
        }
    }

    async loadLicenseRequirements() {
        if (!this.selectedModelId || !this.selectedPlan) {
            return;
        }

        this.isLoading = true;

        try {
            this.licenseLineItems = await getLicenseRequirements({
                modelId: this.selectedModelId,
                planName: this.selectedPlan.name,
                supportTier: this.selectedPlan.supportTier
            });
        } catch (error) {
            this.showError('Unable to load license requirements.', error);
        } finally {
            this.isLoading = false;
        }
    }

    showError(title, error) {
        const message = error?.body?.message || error?.message || 'An unexpected error occurred.';
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant: 'error'
            })
        );
    }
}
