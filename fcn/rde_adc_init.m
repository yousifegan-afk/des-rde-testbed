function st = rde_adc_init(P)
%RDE_ADC_INIT  State of the sample/hold + ADC stage (rde_adc_step): noise streams.
st.rng = rde_rng_init(P.ch.seed + 404, 2*(P.ch.n + 2*P.daq.nf));
end
