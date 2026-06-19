function [sr_time, sr_total] = sensitivity_theta(V, C_bank_trad, C_fx_trad, ...
    t_b_trad, t_c_trad, t_m_trad, r)
    
    V_f    = mean(V);
    bank_f = mean(C_bank_trad);
    fx_f   = mean(C_fx_trad);
    tb_f   = mean(t_b_trad);
    tc_f   = mean(t_c_trad);
    tm_f   = mean(t_m_trad);
    
    % Traditional baseline (theta=1)
    C_time_trad = V_f * (exp(r*(tb_f + tc_f + tm_f)) - 1);
    C_total_trad = bank_f + fx_f + C_time_trad;
    
    theta_grid = [0.8, 0.6, 0.4, 0.2];
    sr_time = zeros(1,4); sr_total = zeros(1,4);
    
    for idx = 1:4
        th = theta_grid(idx);
        C_time_block = V_f * (exp(r*(tb_f + th*tc_f + tm_f)) - 1);
        C_total_block = bank_f + fx_f + C_time_block;
        
        sr_time(idx)  = (C_time_trad - C_time_block) / C_time_trad;
        sr_total(idx) = (C_total_trad - C_total_block) / C_total_trad;
    end
end