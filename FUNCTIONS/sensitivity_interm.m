function [sr_bank, sr_time, sr_total] = sensitivity_interm(V, C_fx_trad, ...
    t_b_trad, t_c_trad, t_m_unit, comm, trans, r)
    
    V_fixed  = mean(V);
    Fb_fixed = mean(comm) + trans;
    t_b_fixed = mean(t_b_trad);
    t_c_fixed = mean(t_c_trad);
    t_m_fixed = mean(t_m_unit);
    fx_fixed  = mean(C_fx_trad);
    
    n_grid = 0:3;
    sr_bank = zeros(1,4); sr_time = sr_bank; sr_total = sr_bank;
    
    C_bank_0 = Fb_fixed;
    C_time_0 = V_fixed * (exp(r*(t_b_fixed + t_c_fixed)) - 1);
    C_total_0 = C_bank_0 + fx_fixed + C_time_0;
    
    for idx = 1:4
        n = n_grid(idx);
        C_bank_n  = Fb_fixed + 25*n;
        C_time_n  = V_fixed * (exp(r*(t_b_fixed + t_c_fixed + n*t_m_fixed)) - 1);
        C_total_n = C_bank_n + fx_fixed + C_time_n;
        
        sr_bank(idx)  = (C_bank_n - C_bank_0) / C_bank_n;
        sr_time(idx)  = (C_time_n - C_time_0) / C_time_n;
        sr_total(idx) = (C_total_n - C_total_0) / C_total_n;
    end
end