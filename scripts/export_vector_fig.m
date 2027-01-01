function export_vector_fig(fig, pdf_path)
%EXPORT_VECTOR_FIG 将 MATLAB 仿真图导出为无限分辨率纯矢量 PDF (自动嵌入中文字体 + 保包络轻量化降采样)
% 用法: export_vector_fig(fig, 'C:\...\figures\L20_xxx.pdf')

    % 1. 统一设置中文字体为 SimSun, 确保矢量 PDF 嵌入字体不缺字、不乱码
    objs = findall(fig, '-property', 'FontName');
    for k = 1:numel(objs)
        try
            set(objs(k), 'FontName', 'SimSun');
        catch
        end
    end

    % 2. 对超过 4000 点的超密集连续曲线执行 min-max 包络保留降采样 (视觉 100% 无损, PDF 秒开不卡顿)
    lines = findall(fig, 'Type', 'line');
    max_pts = 4000;
    for k = 1:numel(lines)
        xd = get(lines(k), 'XData');
        yd = get(lines(k), 'YData');
        n = numel(xd);
        if n > max_pts && isnumeric(xd) && isnumeric(yd) && n == numel(yd)
            nbins = floor(max_pts / 2);
            edges = round(linspace(1, n+1, nbins+1));
            xn = zeros(1, 2*nbins);
            yn = zeros(1, 2*nbins);
            cnt = 0;
            for b = 1:nbins
                i1 = edges(b); i2 = edges(b+1) - 1;
                if i2 < i1, continue; end
                seg = yd(i1:i2);
                [~, imin] = min(seg);
                [~, imax] = max(seg);
                idx1 = i1 + min(imin, imax) - 1;
                idx2 = i1 + max(imin, imax) - 1;
                cnt = cnt + 1; xn(cnt) = xd(idx1); yn(cnt) = yd(idx1);
                if idx2 ~= idx1
                    cnt = cnt + 1; xn(cnt) = xd(idx2); yn(cnt) = yd(idx2);
                end
            end
            set(lines(k), 'XData', xn(1:cnt), 'YData', yn(1:cnt));
        end
    end

    % 3. 导出纯矢量 PDF (无限分辨率, 无位图栅格化)
    exportgraphics(fig, pdf_path, 'ContentType', 'vector');
end
