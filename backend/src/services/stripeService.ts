import { stripe } from '../utils/stripe';
import { supabase } from '../utils/supabase';
import { AppError } from '../middleware/errorHandler';

export async function createCustomer(
  userId: string,
  email: string
): Promise<string> {
  const customer = await stripe.customers.create({
    email,
    metadata: {
      userId,
    },
  });

  await supabase
    .from('users')
    .update({ stripe_customer_id: customer.id })
    .eq('id', userId);

  return customer.id;
}

export async function getOrCreateCustomer(
  userId: string,
  email: string
): Promise<string> {
  const { data: user } = await supabase
    .from('users')
    .select('stripe_customer_id')
    .eq('id', userId)
    .single();

  if (user?.stripe_customer_id) {
    return user.stripe_customer_id;
  }

  return createCustomer(userId, email);
}

export async function createSetupIntent(customerId: string): Promise<string> {
  const setupIntent = await stripe.setupIntents.create({
    customer: customerId,
    payment_method_types: ['card'],
  });

  if (!setupIntent.client_secret) {
    throw new AppError('Failed to create setup intent', 500);
  }

  return setupIntent.client_secret;
}

export async function getPaymentMethods(customerId: string) {
  const paymentMethods = await stripe.paymentMethods.list({
    customer: customerId,
    type: 'card',
  });

  return paymentMethods.data.map((pm) => ({
    id: pm.id,
    brand: pm.card?.brand,
    last4: pm.card?.last4,
    expMonth: pm.card?.exp_month,
    expYear: pm.card?.exp_year,
  }));
}

export async function setDefaultPaymentMethod(
  customerId: string,
  paymentMethodId: string
): Promise<void> {
  await stripe.customers.update(customerId, {
    invoice_settings: {
      default_payment_method: paymentMethodId,
    },
  });
}

export async function chargeCard(
  customerId: string,
  amount: number,
  description: string
): Promise<{ chargeId: string; status: string }> {
  const customer = await stripe.customers.retrieve(customerId);

  if (customer.deleted) {
    throw new AppError('Customer not found', 404);
  }

  const defaultPaymentMethod = customer.invoice_settings?.default_payment_method;

  if (!defaultPaymentMethod) {
    const paymentMethods = await stripe.paymentMethods.list({
      customer: customerId,
      type: 'card',
      limit: 1,
    });

    if (paymentMethods.data.length === 0) {
      throw new AppError('No payment method on file', 400);
    }

    await setDefaultPaymentMethod(customerId, paymentMethods.data[0].id);
  }

  const paymentIntent = await stripe.paymentIntents.create({
    amount: Math.round(amount * 100),
    currency: 'usd',
    customer: customerId,
    description,
    confirm: true,
    automatic_payment_methods: {
      enabled: true,
      allow_redirects: 'never',
    },
  });

  return {
    chargeId: paymentIntent.id,
    status: paymentIntent.status,
  };
}

export async function deletePaymentMethod(paymentMethodId: string): Promise<void> {
  await stripe.paymentMethods.detach(paymentMethodId);
}
